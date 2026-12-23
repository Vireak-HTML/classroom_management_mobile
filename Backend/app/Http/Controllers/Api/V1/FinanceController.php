<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Branch;
use App\Models\Expense;
use App\Models\FeeInvoice;
use App\Models\FeePayment;
use App\Models\User;
use App\Support\SchoolTime;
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
                $overdue = $branch->feeInvoices->filter(fn ($i) => $i->due_date->toDateString() < SchoolTime::today() && $i->paid_amount < $i->amount);

                return [
                    'branch_id' => $branch->id,
                    'branch' => $branch->name,
                    'collected' => $paid,
                    'outstanding' => max(0.0, $billed - $paid),
                    'overdue' => round($overdue->sum(fn ($i) => $i->amount - $i->paid_amount), 2),
                    'collection_rate' => $billed > 0 ? round(($paid / $billed) * 100, 1) : 0.0,
                ];
            });

        return response()->json([
            'fees_collected' => $collected,
            'outstanding' => $outstanding,
            'collection_rate' => $collectionRate,
            'expenses' => $expenses,
            'by_branch' => $byBranch,
            'monthly_collected' => $this->monthlyCollected($branchId ? (int) $branchId : null),
        ]);
    }

    /** Branch › Finance tab. */
    public function branch(Request $request, Branch $branch): JsonResponse
    {
        $this->authorizeBranch($request, $branch->id);

        $invoices = $branch->feeInvoices()->with('student:id,grade_level')->get();
        $totals = fn ($rows) => [
            'collected' => (float) $rows->sum('paid_amount'),
            'outstanding' => round($rows->sum('amount') - $rows->sum('paid_amount'), 2),
            'collection_rate' => $rows->sum('amount') > 0 ? round($rows->sum('paid_amount') / $rows->sum('amount') * 100, 1) : null,
        ];

        return response()->json([
            ...$totals($invoices),
            'by_grade_level' => $invoices->groupBy(fn ($i) => $i->student?->grade_level ?? 'Not set')
                ->map(fn ($rows, $grade) => ['grade_level' => $grade, ...$totals($rows)])
                ->sortBy('grade_level', SORT_NATURAL)->values(),
            'monthly_collected' => $this->monthlyCollected($branch->id),
        ]);
    }

    public function invoices(Request $request): JsonResponse
    {
        $data = $request->validate([
            'branch_id' => ['nullable', 'integer'],
            'student_id' => ['nullable', 'integer'],
            'status' => ['nullable', 'in:paid,partial,unpaid,overdue'],
        ]);
        $user = $request->user();
        $branchId = $user->role === 'branch_manager' ? $user->branch_id : ($data['branch_id'] ?? null);
        $status = $data['status'] ?? null;

        return response()->json(
            FeeInvoice::with(['student:id,name,grade_level', 'branch:id,name'])
                ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
                ->when($data['student_id'] ?? null, fn ($q, $id) => $q->where('student_id', $id))
                // "Overdue" is worked out from the due date rather than stored.
                ->when($status === 'overdue', fn ($q) => $q->whereDate('due_date', '<', SchoolTime::today())->whereColumn('paid_amount', '<', 'amount'))
                ->when($status && $status !== 'overdue', fn ($q) => $q->where('status', $status))
                ->orderBy('due_date')->get()
        );
    }

    private function authorizeBranch(Request $request, int $branchId): void
    {
        $user = $request->user();
        abort_if($user->role === 'branch_manager' && (int) $user->branch_id !== $branchId, 403, 'Forbidden for this branch.');
    }

    /** Payments received in each of the last six months, oldest first. */
    private function monthlyCollected(?int $branchId): array
    {
        $start = now()->startOfMonth()->subMonths(5);
        $payments = FeePayment::where('paid_at', '>=', $start)
            ->when($branchId, fn ($q) => $q->whereHas('invoice', fn ($i) => $i->where('branch_id', $branchId)))
            ->get(['amount', 'paid_at'])
            ->groupBy(fn ($p) => $p->paid_at->format('Y-m'));

        return collect(range(0, 5))->map(function ($offset) use ($start, $payments) {
            $month = $start->copy()->addMonths($offset)->format('Y-m');

            return ['month' => $month, 'collected' => round((float) $payments->get($month, collect())->sum('amount'), 2)];
        })->all();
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

        $this->authorizeBranch($request, (int) $data['branch_id']);
        $student = User::findOrFail($data['student_id']);
        if ($student->role !== 'student' || (int) $student->branch_id !== (int) $data['branch_id']) {
            return response()->json(['message' => 'Choose a student of this branch.'], 422);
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
        $this->authorizeBranch($request, (int) $invoice->branch_id);
        $data = $request->validate(['paid_amount' => ['required', 'numeric', 'min:0.01']]);

        $updated = DB::transaction(function () use ($invoice, $data, $request) {
            $locked = FeeInvoice::lockForUpdate()->findOrFail($invoice->id);
            $newPaid = min((float) $locked->amount, (float) $locked->paid_amount + (float) $data['paid_amount']);
            $received = round($newPaid - (float) $locked->paid_amount, 2);
            if ($received > 0) {
                $locked->payments()->create(['amount' => $received, 'paid_at' => now(), 'recorded_by' => $request->user()->id]);
            }
            $status = $newPaid >= (float) $locked->amount ? 'paid' : 'partial';

            $locked->update([
                'paid_amount' => $newPaid,
                'status' => $status,
                'paid_at' => $locked->paid_at ?? ($status === 'paid' ? now() : null),
            ]);

            return $locked->fresh();
        });

        return response()->json($updated);
    }
}
