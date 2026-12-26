<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Branch;
use App\Models\Expense;
use App\Models\FeeInvoice;
use App\Models\FeePayment;
use App\Models\User;
use App\Services\SchoolMetrics;
use App\Support\SchoolTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class FinanceController extends Controller
{
    public function __construct(private SchoolMetrics $metrics) {}

    public function summary(Request $request): JsonResponse
    {
        $branchId = $this->branchFilter($request);

        // Added up by the database, because a school has thousands of invoices after a few years.
        $perBranch = FeeInvoice::when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->groupBy('branch_id')
            ->selectRaw('branch_id, SUM(amount) AS billed, SUM(paid_amount) AS paid')
            ->selectRaw('SUM(CASE WHEN due_date < ? AND paid_amount < amount THEN amount - paid_amount ELSE 0 END) AS overdue', [SchoolTime::today()])
            ->toBase()->get()->keyBy('branch_id');
        $totals = $this->totals($perBranch->sum('billed'), $perBranch->sum('paid'));
        $expenses = (float) Expense::when($branchId, fn ($q) => $q->where('branch_id', $branchId))->sum('amount');

        $byBranch = Branch::when($branchId, fn ($q) => $q->where('id', $branchId))
            ->get(['id', 'name'])
            ->map(fn (Branch $branch) => [
                'branch_id' => $branch->id,
                'branch' => $branch->name,
                ...$this->totals($perBranch[$branch->id]->billed ?? 0, $perBranch[$branch->id]->paid ?? 0),
                'overdue' => round((float) ($perBranch[$branch->id]->overdue ?? 0), 2),
            ]);

        return response()->json([
            'fees_collected' => $totals['collected'],
            'outstanding' => $totals['outstanding'],
            'collection_rate' => $totals['collection_rate'],
            'expenses' => $expenses,
            'by_branch' => $byBranch,
            'monthly_collected' => $this->monthlyCollected($branchId),
        ]);
    }

    private function totals(float $billed, float $paid): array
    {
        return [
            'collected' => round($paid, 2),
            'outstanding' => max(0.0, round($billed - $paid, 2)),
            'collection_rate' => $this->metrics->percent($paid, $billed), // null without anything billed, which isn't 0%
        ];
    }

    /** Branch › Finance tab. */
    public function branch(Request $request, Branch $branch): JsonResponse
    {
        $this->authorizeBranch($request, $branch->id);

        $perGrade = $branch->feeInvoices()
            ->join('users', 'users.id', '=', 'fee_invoices.student_id')
            ->groupBy('users.grade_level')
            ->selectRaw('users.grade_level, SUM(fee_invoices.amount) AS billed, SUM(fee_invoices.paid_amount) AS paid')
            ->toBase()->get();

        return response()->json([
            ...$this->totals($perGrade->sum('billed'), $perGrade->sum('paid')),
            'by_grade_level' => $perGrade
                ->map(fn ($row) => ['grade_level' => $row->grade_level ?? 'Not set', ...$this->totals($row->billed, $row->paid)])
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
        $months = collect(range(5, 0))->map(fn (int $ago) => now()->startOfMonth()->subMonths($ago));
        $query = FeePayment::where('paid_at', '>=', $months[0])
            ->when($branchId, fn ($q) => $q->whereHas('invoice', fn ($i) => $i->where('branch_id', $branchId)));
        foreach ($months as $i => $start) {
            $query->selectRaw("SUM(CASE WHEN paid_at >= ? AND paid_at < ? THEN amount ELSE 0 END) AS month_$i", [$start, $start->copy()->addMonth()]);
        }
        $sums = $query->toBase()->first();

        return $months->map(fn ($start, $i) => ['month' => $start->format('Y-m'), 'collected' => round((float) $sums->{"month_$i"}, 2)])->all();
    }

    public function storeInvoice(Request $request): JsonResponse
    {
        $data = $request->validate([
            'branch_id' => ['required', 'integer', 'exists:branches,id'],
            'student_id' => ['required', 'integer', 'exists:users,id'],
            'title' => ['required', 'string', 'max:255'],
            'amount' => ['required', 'numeric', 'between:0.01,9999999999'],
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
        $data = $request->validate(['paid_amount' => ['required', 'numeric', 'between:0.01,9999999999']]);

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
