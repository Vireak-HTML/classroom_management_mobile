<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\SchoolClass;
use App\Services\SchoolMetrics;
use App\Support\SchoolTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Class Details (both roles) and the student Grade Breakdown screen. */
class ClassProgressController extends Controller
{
    public function __construct(private SchoolMetrics $metrics) {}

    public function overview(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $user = $request->user();
        abort_unless($schoolClass->isVisibleTo($user), 403, 'Forbidden for this class.');

        $published = fn () => $schoolClass->assignments()->where('status', 'published');
        $upNext = $published()->where('due_at', '>=', now())
            ->when($user->role === 'student', fn ($q) => $q
                ->whereDoesntHave('submissions', fn ($s) => $s->where('student_id', $user->id)))
            ->orderBy('due_at')->take(5)->get(['id', 'title', 'points', 'due_at']);

        $base = [
            'class' => $schoolClass->load('teacher:id,name,avatar_url')->loadCount('students'),
            'up_next' => $upNext,
        ];

        if ($user->role === 'student') {
            $stats = $this->metrics->forStudents([$user->id], $schoolClass->id)[$user->id];

            return response()->json([...$base, ...$this->visibleStats($schoolClass, $stats)]);
        }

        $today = $schoolClass->attendanceRecords()->whereDate('attendance_date', SchoolTime::today())->pluck('status');

        $schoolClass->makeVisible('class_code');

        return response()->json([
            ...$base,
            'attendance_today' => [
                'submitted' => $today->isNotEmpty(),
                'present' => $today->filter(fn ($status) => $status !== 'absent')->count(),
                'total' => $schoolClass->students_count,
            ],
            'class_average' => $this->metrics->forClasses([$schoolClass->id])[$schoolClass->id]['average_grade'],
            'due_this_week' => $published()->whereBetween('due_at', [SchoolTime::now()->startOfWeek()->utc(), SchoolTime::now()->endOfWeek()->utc()])->count(),
        ]);
    }

    public function myGrades(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $user = $request->user();
        abort_unless($schoolClass->isVisibleTo($user), 403, 'Forbidden for this class.');

        $assignmentIds = $schoolClass->assignments()->where('status', 'published')->pluck('id');
        $submissions = $user->submissions()->whereIn('assignment_id', $assignmentIds);
        $stats = $this->metrics->forStudents([$user->id], $schoolClass->id)[$user->id];
        $response = [
            'class' => $schoolClass->only(['id', 'name', 'subject']),
            ...$this->visibleStats($schoolClass, $stats),
            'completed' => (clone $submissions)->count(),
            'total' => $assignmentIds->count(),
            'top_percent' => null,
            'recent' => [],
            'term_progress' => [],
        ];

        if (! $schoolClass->show_grades_to_students) {
            return response()->json($response);
        }

        $graded = $submissions->with('assignment:id,title,points')->whereNotNull('score')->latest('graded_at')->get()
            ->filter(fn ($s) => $s->assignment->points > 0)
            ->map(function ($s) {
                $percent = round($s->score / $s->assignment->points * 100, 1);

                return [
                    'submission_id' => $s->id,
                    'assignment_id' => $s->assignment_id,
                    'title' => $s->assignment->title,
                    'score' => $s->score,
                    'points' => $s->assignment->points,
                    'percent' => $percent,
                    'letter' => $this->metrics->letter($percent),
                    'feedback' => $s->feedback,
                    'graded_at' => $s->graded_at,
                ];
            })->values();

        if ($stats['average_grade'] !== null) {
            $averages = collect($this->metrics->forStudents($schoolClass->students()->pluck('users.id'), $schoolClass->id))
                ->pluck('average_grade')->filter(fn ($grade) => $grade !== null);
            $rank = $averages->filter(fn ($grade) => $grade > $stats['average_grade'])->count() + 1;
            $response['top_percent'] = (int) ceil($rank / $averages->count() * 100);
        }

        $response['recent'] = $graded;
        $response['term_progress'] = $graded->filter(fn ($g) => $g['graded_at'])->reverse()
            ->groupBy(fn ($g) => $g['graded_at']->format('Y-m'))
            ->map(fn ($month, $key) => ['month' => $key, 'average' => round($month->avg('percent'), 1)])
            ->values();

        return response()->json($response);
    }

    /** Respects the "Show grades to students" class setting. */
    private function visibleStats(SchoolClass $schoolClass, array $stats): array
    {
        $visible = $schoolClass->show_grades_to_students;

        return [
            'grades_visible' => $visible,
            'average_grade' => $visible ? $stats['average_grade'] : null,
            'letter' => $visible ? $stats['letter'] : null,
            'attendance_rate' => $stats['attendance_rate'],
            'absences' => $stats['absences'],
            'missing_work' => $stats['missing_work'],
        ];
    }
}
