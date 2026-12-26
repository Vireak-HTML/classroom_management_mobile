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
use Carbon\CarbonInterface;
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

        // Plain rows with only what the list shows. Thousands of whole invoices don't fit in the server's memory.
        $invoices = FeeInvoice::join('users', 'users.id', '=', 'student_id')->join('branches', 'branches.id', '=', 'fee_invoices.branch_id')
            ->when($branchId, fn ($q) => $q->where('fee_invoices.branch_id', $branchId))
            ->when($data['student_id'] ?? null, fn ($q, $id) => $q->where('student_id', $id))
            // "Overdue" is worked out from the due date rather than stored.
            ->when($status === 'overdue', fn ($q) => $q->where('due_date', '<', SchoolTime::today())->whereColumn('paid_amount', '<', 'amount'))
            ->when($status && $status !== 'overdue', fn ($q) => $q->where('fee_invoices.status', $status))
            ->orderBy('due_date')->orderBy('fee_invoices.id')
            ->toBase()->get(['fee_invoices.id', 'title', 'amount', 'paid_amount', 'due_date', 'fee_invoices.status', 'student_id', 'users.name AS student', 'grade_level', 'fee_invoices.branch_id', 'branches.name AS branch']);

        return response()->json($invoices->map(fn ($i) => [
            'id' => $i->id,
            'title' => $i->title,
            'amount' => (float) $i->amount,
            'paid_amount' => (float) $i->paid_amount,
            'due_date' => substr($i->due_date, 0, 10),
            'status' => $i->status,
            'student' => ['id' => $i->student_id, 'name' => $i->student, 'grade_level' => $i->grade_level],
            'branch' => ['id' => $i->branch_id, 'name' => $i->branch],
        ]));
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

    public function invoice(Request $request, FeeInvoice $invoice): JsonResponse
    {
        $this->authorizeBranch($request, (int) $invoice->branch_id);

        return response()->json($invoice->load([
            'student:id,name,grade_level,student_code', 'branch:id,name',
            'payments' => fn ($q) => $q->with('recorder:id,name')->latest('paid_at')->latest('id'),
        ]));
    }

    public function destroyInvoice(Request $request, FeeInvoice $invoice): JsonResponse
    {
        $this->authorizeBranch($request, (int) $invoice->branch_id);
        DB::transaction(function () use ($invoice) {
            $locked = FeeInvoice::lockForUpdate()->findOrFail($invoice->id);
            abort_if($locked->paid_amount > 0 || $locked->payments()->exists(), 422, 'This invoice has payments, so it cannot be deleted.');
            $locked->delete();
        });

        return response()->json(['message' => 'Invoice deleted.']);
    }

    public function recordPayment(Request $request, FeeInvoice $invoice): JsonResponse
    {
        $this->authorizeBranch($request, (int) $invoice->branch_id);
        $data = $request->validate([
            'paid_amount' => ['required', 'numeric', 'between:0.01,9999999999'],
            'paid_on' => ['bail', 'nullable', 'string', 'date_format:Y-m-d', 'after:2000-01-01', 'before_or_equal:'.SchoolTime::today()],
        ]);
        $day = $data['paid_on'] ?? SchoolTime::today();
        // Midday, so that an earlier day is the same date in UTC and at the school.
        $paidAt = $day === SchoolTime::today() ? now() : SchoolTime::startOf($day)->addHours(12);

        $updated = DB::transaction(function () use ($invoice, $data, $paidAt, $request) {
            $locked = FeeInvoice::lockForUpdate()->findOrFail($invoice->id);
            $received = round(min($locked->amount - $locked->paid_amount, (float) $data['paid_amount']), 2);
            if ($received > 0) {
                $locked->payments()->create(['amount' => $received, 'paid_at' => $paidAt, 'recorded_by' => $request->user()->id]);
                $this->applyPayments($locked, $locked->paid_amount + $received, $paidAt);
            }

            return $locked->fresh();
        });

        return response()->json($updated);
    }

    /** For a payment that was entered by mistake. */
    public function destroyPayment(FeePayment $payment): JsonResponse
    {
        $invoice = DB::transaction(function () use ($payment) {
            $locked = FeeInvoice::lockForUpdate()->findOrFail($payment->fee_invoice_id);
            // Nothing is deleted when someone else has just taken back the same payment.
            if ($locked->payments()->whereKey($payment->id)->delete()) {
                $this->applyPayments($locked, $locked->paid_amount - $payment->amount, null);
            }

            return $locked->fresh();
        });

        return response()->json($invoice);
    }

    private function applyPayments(FeeInvoice $invoice, float $paid, ?CarbonInterface $paidAt): void
    {
        $paid = max(0.0, round($paid, 2));
        $isPaid = $paid >= $invoice->amount;

        $invoice->update([
            'paid_amount' => $paid,
            'status' => $isPaid ? 'paid' : ($paid > 0 ? 'partial' : 'unpaid'),
            'paid_at' => $isPaid ? ($invoice->paid_at ?? $paidAt) : null,
        ]);
    }

    public function expenses(Request $request): JsonResponse
    {
        $branchId = $this->branchFilter($request);

        return response()->json(
            Expense::with('branch:id,name')
                ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
                ->latest('incurred_on')->latest('id')->get()
        );
    }

    public function storeExpense(Request $request): JsonResponse
    {
        $data = $request->validate([
            'branch_id' => ['required', 'integer', 'exists:branches,id'],
            'category' => ['required', 'string', 'max:120'],
            'description' => ['nullable', 'string', 'max:255'],
            'amount' => ['required', 'numeric', 'between:0.01,9999999999'],
            'incurred_on' => ['bail', 'required', 'string', 'date_format:Y-m-d', 'after:2000-01-01', 'before_or_equal:'.SchoolTime::today()],
        ]);
        $this->authorizeBranch($request, (int) $data['branch_id']);

        return response()->json(Expense::create($data)->load('branch:id,name'), 201);
    }

    public function destroyExpense(Request $request, Expense $expense): JsonResponse
    {
        $this->authorizeBranch($request, (int) $expense->branch_id);
        $expense->delete();

        return response()->json(['message' => 'Expense deleted.']);
    }
}
