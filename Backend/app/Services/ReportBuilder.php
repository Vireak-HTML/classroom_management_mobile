<?php

namespace App\Services;

use App\Models\Branch;
use App\Models\FeeInvoice;
use App\Models\SchoolClass;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;

/**
 * Builds the data behind each card on the Reports screen. Every report has a `summary`
 * for the KPI tiles and `columns` + `rows` for the table, which is also what CSV exports use.
 */
class ReportBuilder
{
    public const TITLES = [
        'attendance' => 'Attendance summary',
        'academics' => 'Grade report',
        'enrollment' => 'Enrollment',
        'finance' => 'Finance summary',
        'staff' => 'Staff report',
        'overview' => 'Branch comparison',
    ];

    /** Report types that show fees or collection rates */
    public const FINANCE_TYPES = ['finance', 'overview'];

    public function __construct(private SchoolMetrics $metrics) {}

    public function build(string $type, ?int $branchId, ?string $from, ?string $to): array
    {
        return match ($type) {
            'attendance' => $this->attendance($branchId, $from, $to),
            'academics' => $this->academics($branchId, $from, $to),
            'enrollment' => $this->enrollment($branchId, $from, $to),
            'finance' => $this->finance($branchId, $from, $to),
            'staff' => $this->staff($branchId),
            'overview' => $this->overview($branchId, $from, $to),
        };
    }

    private function branches(?int $branchId): Collection
    {
        return Branch::when($branchId, fn ($q) => $q->where('id', $branchId))->orderBy('name')->get();
    }

    private function attendance(?int $branchId, ?string $from, ?string $to): array
    {
        $days = $this->metrics->attendanceByDay($branchId, $from, $to);
        $rate = fn (Collection $rows) => $this->metrics->percent($rows->sum('total') - $rows->sum('absent'), $rows->sum('total'));

        $rows = $this->branches($branchId)->map(function (Branch $branch) use ($days, $rate) {
            $own = $days->where('branch_id', $branch->id);

            return [
                'branch' => $branch->name,
                'attendance' => $rate($own),
                'late' => $this->metrics->percent($own->sum('late'), $own->sum('total')),
                'absent' => $this->metrics->percent($own->sum('absent'), $own->sum('total')),
                'target' => $branch->attendance_target,
            ];
        });

        $ranked = $rows->whereNotNull('attendance')->sortByDesc('attendance')->values();
        $target = round((float) $rows->avg('target'), 1);

        return [
            'summary' => [
                'average_attendance' => $rate($days),
                'target' => $target,
                'best_branch' => $ranked->first(),
                'lowest_branch' => $ranked->last(),
                'days_below_target' => $days->groupBy('day')->filter(fn ($day) => $rate($day) < $target)->count(),
            ],
            'trend' => $days->groupBy(fn ($row) => Carbon::parse($row->day)->startOfWeek()->toDateString())
                ->map(fn ($week, $start) => ['week_of' => $start, 'attendance' => $rate($week)])
                ->values()->all(),
            'columns' => ['branch', 'attendance', 'late', 'absent', 'target'],
            'rows' => $rows->values()->all(),
        ];
    }

    private function academics(?int $branchId, ?string $from, ?string $to): array
    {
        $rows = $this->metrics->subjectAverages($branchId, from: $from, to: $to);
        $graded = $rows->sum('graded');

        return [
            'summary' => [
                'average_grade' => $graded > 0 ? round($rows->sum(fn ($r) => $r->average * $r->graded) / $graded, 1) : null,
                'graded_submissions' => $graded,
                'grade_distribution' => $this->metrics->gradeDistribution($branchId, $from, $to),
            ],
            'columns' => ['subject', 'average', 'graded'],
            'rows' => $rows->map(fn ($r) => (array) $r)->all(),
        ];
    }

    private function enrollment(?int $branchId, ?string $from, ?string $to): array
    {
        $students = User::where('role', 'student')
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->get(['id', 'grade_level', 'created_at']);
        $isNew = fn ($s) => $s->created_at
            && (! $from || $s->created_at->toDateString() >= $from)
            && (! $to || $s->created_at->toDateString() <= $to);

        $rows = $students->groupBy(fn ($s) => $s->grade_level ?? 'Not set')
            ->map(fn ($group, $grade) => ['grade_level' => $grade, 'students' => $group->count(), 'new' => $group->filter($isNew)->count()])
            ->sortBy('grade_level', SORT_NATURAL)->values();

        return [
            'summary' => ['students' => $students->count(), 'new' => $rows->sum('new')],
            'columns' => ['grade_level', 'students', 'new'],
            'rows' => $rows->all(),
        ];
    }

    private function finance(?int $branchId, ?string $from, ?string $to): array
    {
        $invoices = FeeInvoice::query()
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->when($from, fn ($q) => $q->whereDate('due_date', '>=', $from))
            ->when($to, fn ($q) => $q->whereDate('due_date', '<=', $to))
            ->get(['branch_id', 'amount', 'paid_amount']);
        $totals = fn (Collection $rows) => [
            'billed' => round($rows->sum('amount'), 2),
            'collected' => round($rows->sum('paid_amount'), 2),
            'outstanding' => round($rows->sum('amount') - $rows->sum('paid_amount'), 2),
            'collection_rate' => $this->metrics->percent($rows->sum('paid_amount'), $rows->sum('amount')),
        ];

        return [
            'summary' => $totals($invoices),
            'columns' => ['branch', 'billed', 'collected', 'outstanding', 'collection_rate'],
            'rows' => $this->branches($branchId)
                ->map(fn (Branch $b) => ['branch' => $b->name, ...$totals($invoices->where('branch_id', $b->id))])->all(),
        ];
    }

    private function staff(?int $branchId): array
    {
        $staff = User::with('branch:id,name')->withCount('teachingClasses')->withOnLeave()
            ->whereIn('role', ['teacher', 'branch_manager', 'staff'])
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->orderBy('name')->get();

        return [
            'summary' => [
                'staff' => $staff->count(),
                'teachers' => $staff->where('role', 'teacher')->count(),
                'on_leave' => $staff->where('on_leave', true)->count(),
            ],
            'columns' => ['name', 'role', 'branch', 'subject', 'classes', 'status'],
            'rows' => $staff->map(fn (User $u) => [
                'name' => $u->name,
                'role' => $u->role,
                'branch' => $u->branch?->name,
                'subject' => $u->subject,
                'classes' => $u->teaching_classes_count,
                'status' => $u->on_leave ? 'on_leave' : 'active',
            ])->all(),
        ];
    }

    private function overview(?int $branchId, ?string $from, ?string $to): array
    {
        // Same branches() order as below, so rows line up by index (branch names are not unique).
        $attendance = $this->attendance($branchId, $from, $to)['rows'];
        $finance = $this->finance($branchId, $from, $to)['rows'];
        $grades = $this->metrics->subjectAverages($branchId, byBranch: true, from: $from, to: $to)->groupBy('branch_id');
        $people = User::whereIn('role', ['student', 'teacher'])->whereNotNull('branch_id')
            ->groupBy('branch_id', 'role')->selectRaw('branch_id, role, COUNT(*) as total')->get();
        $classes = SchoolClass::whereNotNull('branch_id')->groupBy('branch_id')->selectRaw('branch_id, COUNT(*) as total')->pluck('total', 'branch_id');

        $rows = $this->branches($branchId)->map(function (Branch $b, int $i) use ($attendance, $finance, $grades, $people, $classes) {
            $own = $grades->get($b->id, collect());
            $count = fn ($role) => (int) ($people->where('branch_id', $b->id)->firstWhere('role', $role)->total ?? 0);

            return [
                'branch' => $b->name,
                'students' => $count('student'),
                'teachers' => $count('teacher'),
                'classes' => (int) ($classes[$b->id] ?? 0),
                'attendance' => $attendance[$i]['attendance'],
                'average_grade' => $own->sum('graded') > 0
                    ? round($own->sum(fn ($r) => $r->average * $r->graded) / $own->sum('graded'), 1)
                    : null,
                'collection_rate' => $finance[$i]['collection_rate'],
            ];
        });

        return [
            'summary' => ['branches' => $rows->count(), 'students' => $rows->sum('students'), 'teachers' => $rows->sum('teachers')],
            'columns' => ['branch', 'students', 'teachers', 'classes', 'attendance', 'average_grade', 'collection_rate'],
            'rows' => $rows->all(),
        ];
    }
}
