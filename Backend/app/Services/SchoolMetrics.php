<?php

namespace App\Services;

use App\Models\SchoolSetting;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * Grade and attendance figures shared by the mobile app, the web portal and reports.
 * Everything is aggregated in SQL so list screens do not run one query per row.
 */
class SchoolMetrics
{
    /** Below either of these a student is shown as "At risk". */
    public const ATTENDANCE_CONCERN = 85;

    public const GRADE_CONCERN = 75;

    /** Below this a branch triggers the low attendance alert. */
    public const LOW_BRANCH_ATTENDANCE = 92;

    /** Read once, because a class list needs it for every student. */
    private ?Collection $scale = null;

    /** The grade from the school's grading scale. */
    public function letter(?float $percent): ?string
    {
        return $percent === null ? null : $this->scale()->first(fn ($row) => $percent >= $row['min'])['grade'] ?? null;
    }

    private function scale(): Collection
    {
        return $this->scale ??= SchoolSetting::gradingScale();
    }

    /**
     * @param  iterable<int>  $studentIds
     * @return array<int, array{average_grade: ?float, letter: ?string, attendance_rate: ?float, absences: int, missing_work: int, status: string}>
     */
    public function forStudents(iterable $studentIds, ?int $classId = null): array
    {
        $ids = collect($studentIds)->all();
        if ($ids === []) {
            return [];
        }

        $grades = $this->scored()
            ->whereIn('submissions.student_id', $ids)
            ->when($classId, fn ($q) => $q->where('assignments.school_class_id', $classId))
            ->groupBy('submissions.student_id')
            ->selectRaw('submissions.student_id, SUM(submissions.score) * 100.0 / SUM(assignments.points) as average')
            ->pluck('average', 'student_id');

        $attendance = DB::table('attendance_records')
            ->whereIn('student_id', $ids)
            ->when($classId, fn ($q) => $q->where('school_class_id', $classId))
            ->groupBy('student_id')
            ->selectRaw("student_id, COUNT(*) as total, SUM(CASE WHEN status = 'absent' THEN 1 ELSE 0 END) as absent")
            ->get()->keyBy('student_id');

        $missing = DB::table('class_enrollments')
            ->join('assignments', 'assignments.school_class_id', '=', 'class_enrollments.school_class_id')
            ->leftJoin('submissions', fn ($join) => $join
                ->on('submissions.assignment_id', '=', 'assignments.id')
                ->on('submissions.student_id', '=', 'class_enrollments.student_id'))
            ->whereIn('class_enrollments.student_id', $ids)
            ->when($classId, fn ($q) => $q->where('class_enrollments.school_class_id', $classId))
            ->where('assignments.status', 'published')
            ->where('assignments.due_at', '<', now())
            ->whereNull('submissions.id')
            ->groupBy('class_enrollments.student_id')
            ->selectRaw('class_enrollments.student_id, COUNT(*) as total')
            ->pluck('total', 'student_id');

        $result = [];
        foreach ($ids as $id) {
            $grade = isset($grades[$id]) ? round((float) $grades[$id], 1) : null;
            $row = $attendance->get($id);
            $rate = $row ? $this->percent($row->total - $row->absent, $row->total) : null;

            $result[$id] = [
                'average_grade' => $grade,
                'letter' => $this->letter($grade),
                'attendance_rate' => $rate,
                'absences' => (int) ($row->absent ?? 0),
                'missing_work' => (int) ($missing[$id] ?? 0),
                'status' => ($rate !== null && $rate < self::ATTENDANCE_CONCERN) || ($grade !== null && $grade < self::GRADE_CONCERN)
                    ? 'at_risk'
                    : 'on_track',
            ];
        }

        return $result;
    }

    /**
     * @param  iterable<int>  $classIds
     * @return array<int, array{average_grade: ?float, attendance_rate: ?float}>
     */
    public function forClasses(iterable $classIds): array
    {
        $ids = collect($classIds)->all();

        $grades = $this->scored()
            ->whereIn('assignments.school_class_id', $ids)
            ->groupBy('assignments.school_class_id')
            ->selectRaw('assignments.school_class_id, AVG(submissions.score * 100.0 / assignments.points) as average')
            ->pluck('average', 'school_class_id');

        $attendance = DB::table('attendance_records')
            ->whereIn('school_class_id', $ids)
            ->groupBy('school_class_id')
            ->selectRaw("school_class_id, COUNT(*) as total, SUM(CASE WHEN status = 'absent' THEN 1 ELSE 0 END) as absent")
            ->get()->keyBy('school_class_id');

        $result = [];
        foreach ($ids as $id) {
            $row = $attendance->get($id);
            $result[$id] = [
                'average_grade' => isset($grades[$id]) ? round((float) $grades[$id], 1) : null,
                'attendance_rate' => $row ? $this->percent($row->total - $row->absent, $row->total) : null,
            ];
        }

        return $result;
    }

    /** Average percentage per subject, optionally split by branch. */
    public function subjectAverages(?int $branchId = null, ?int $studentId = null, bool $byBranch = false, ?string $from = null, ?string $to = null): Collection
    {
        $columns = $byBranch ? ['school_classes.branch_id', 'school_classes.subject'] : ['school_classes.subject'];

        return $this->scored($branchId, $from, $to)
            ->when($studentId, fn ($q) => $q->where('submissions.student_id', $studentId))
            ->groupBy($columns)
            ->orderBy('school_classes.subject')
            ->select($columns)
            ->selectRaw('AVG(submissions.score * 100.0 / assignments.points) as average, COUNT(*) as graded')
            ->get()
            ->map(function ($row) {
                $row->average = round((float) $row->average, 1);
                $row->graded = (int) $row->graded;

                return $row;
            });
    }

    /**
     * The school's grading scale, with the share of graded work in each grade.
     *
     * @return array<int, array{grade: string, min: int|float, max: int|float, percent: float}>
     */
    public function gradeDistribution(?int $branchId = null, ?string $from = null, ?string $to = null): array
    {
        $percent = 'submissions.score * 100.0 / assignments.points';
        $columns = ['COUNT(*) as total'];
        $below = '';
        foreach ($this->scale() as $i => $row) {
            $min = (float) $row['min'];
            $columns[] = "SUM(CASE WHEN $percent >= $min$below THEN 1 ELSE 0 END) as grade_$i";
            $below = " AND $percent < $min";
        }
        $counts = $this->scored($branchId, $from, $to)->selectRaw(implode(', ', $columns))->first();

        return $this->scale()->map(fn ($row, $i) => [
            'grade' => $row['grade'],
            'min' => $row['min'],
            'max' => $row['max'],
            'percent' => $counts->total > 0 ? round($counts->{"grade_$i"} / $counts->total * 100) : 0,
        ])->all();
    }

    /** Attendance counts per branch and day: branch_id, day, total, late, absent. */
    public function attendanceByDay(?int $branchId = null, ?string $from = null, ?string $to = null): Collection
    {
        return DB::table('attendance_records')
            ->join('school_classes', 'school_classes.id', '=', 'attendance_records.school_class_id')
            ->when($branchId, fn ($q) => $q->where('school_classes.branch_id', $branchId))
            ->when($from, fn ($q) => $q->whereDate('attendance_date', '>=', $from))
            ->when($to, fn ($q) => $q->whereDate('attendance_date', '<=', $to))
            ->groupBy('school_classes.branch_id', 'attendance_date')
            ->orderBy('attendance_date')
            ->selectRaw("school_classes.branch_id, attendance_date as day, COUNT(*) as total,
                SUM(CASE WHEN attendance_records.status = 'late' THEN 1 ELSE 0 END) as late,
                SUM(CASE WHEN attendance_records.status = 'absent' THEN 1 ELSE 0 END) as absent")
            ->get();
    }

    public function percent(float|int $part, float|int $whole): ?float
    {
        return $whole > 0 ? round($part / $whole * 100, 1) : null;
    }

    private function scored(?int $branchId = null, ?string $from = null, ?string $to = null): Builder
    {
        return DB::table('submissions')
            ->join('assignments', 'assignments.id', '=', 'submissions.assignment_id')
            ->join('school_classes', 'school_classes.id', '=', 'assignments.school_class_id')
            ->whereNotNull('submissions.score')
            ->where('assignments.points', '>', 0)
            ->when($branchId, fn ($q) => $q->where('school_classes.branch_id', $branchId))
            ->when($from, fn ($q) => $q->whereDate('submissions.graded_at', '>=', $from))
            ->when($to, fn ($q) => $q->whereDate('submissions.graded_at', '<=', $to));
    }
}
