<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Branch;
use App\Models\Expense;
use App\Models\FeeInvoice;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class FinanceController extends Controller
{
    public function summary(Request $request): JsonResponse
    {
        $branchId = $request->user()->role === 'branch_manager'
            ? $request->user()->branch_id
            : $request->query('branch_id');

        $invoices = FeeInvoice::when($branchId, fn ($q) => $q->where('branch_id', $branchId))->get();
        $collected = (float) $invoices->sum('paid_amount');
        $totalBilled = (float) $invoices->sum('amount');
        $outstanding = max(0.0, $totalBilled - $collected);
        $collectionRate = $totalBilled > 0 ? round(($collected / $totalBilled) * 100, 1) : 0.0;
        $expenses = (float) Expense::when($branchId, fn ($q) => $q->where('branch_id', $branchId))->sum('amount');

        $byBranch = Branch::when($branchId, fn ($q) => $q->where('id', $branchId))
            ->with('feeInvoices')
            ->get()
            ->map(function (Branch $branch) {
                $billed = (float) $branch->feeInvoices->sum('amount');
                $paid = (float) $branch->feeInvoices->sum('paid_amount');

                return [
                    'branch_id' => $branch->id,
                    'branch' => $branch->name,
                    'collected' => $paid,
                    'outstanding' => max(0.0, $billed - $paid),
                    'collection_rate' => $billed > 0 ? round(($paid / $billed) * 100, 1) : 0.0,
                ];
            });

        return response()->json([
            'fees_collected' => $collected,
            'outstanding' => $outstanding,
            'collection_rate' => $collectionRate,
            'expenses' => $expenses,
            'by_branch' => $byBranch,
        ]);
    }

    public function storeInvoice(Request $request): JsonResponse
    {
        $data = $request->validate([
            'branch_id' => ['required', 'exists:branches,id'],
            'student_id' => ['required', 'exists:users,id'],
            'title' => ['required', 'string', 'max:255'],
            'amount' => ['required', 'numeric', 'min:0.01'],
            'due_date' => ['required', 'date'],
        ]);

        $student = User::findOrFail($data['student_id']);
        if ($student->role !== 'student') {
            return response()->json(['message' => 'Invoices can only be assigned to student accounts.'], 422);
        }

        $invoice = FeeInvoice::create([
            ...$data,
            'paid_amount' => 0,
            'status' => 'unpaid',
        ]);

        return response()->json($invoice, 201);
    }

    public function recordPayment(Request $request, FeeInvoice $invoice): JsonResponse
    {
        $data = $request->validate(['paid_amount' => ['required', 'numeric', 'min:0.01']]);

        $updated = DB::transaction(function () use ($invoice, $data) {
            $locked = FeeInvoice::lockForUpdate()->findOrFail($invoice->id);
            $newPaid = min((float) $locked->amount, (float) $locked->paid_amount + (float) $data['paid_amount']);
            $status = $newPaid >= (float) $locked->amount ? 'paid' : 'partial';

            $locked->update([
                'paid_amount' => $newPaid,
                'status' => $status,
                'paid_at' => $status === 'paid' ? now() : $locked->paid_at,
            ]);

            return $locked->fresh();
        });

        return response()->json($updated);
    }
}
