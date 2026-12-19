<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\Assignment;
use App\Models\SchoolClass;
use App\Models\Submission;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AssignmentController extends Controller
{
    private function authorizeClassTeacher(Request $request, SchoolClass $schoolClass): void
    {
        if ((int) $schoolClass->teacher_id !== (int) $request->user()->id) {
            abort(403, 'Only the class teacher can perform this action.');
        }
    }

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $classId = $request->query('school_class_id');

        $query = Assignment::with('schoolClass')
            ->when($classId, fn ($q) => $q->where('school_class_id', $classId));

        match ($user->role) {
            'teacher' => $query->whereHas('schoolClass', fn ($q) => $q->where('teacher_id', $user->id)),
            'student' => $query
                ->where('status', 'published')
                ->whereHas('schoolClass.students', fn ($q) => $q->where('users.id', $user->id))
                ->with(['submissions' => fn ($q) => $q->where('student_id', $user->id)]),
            'branch_manager' => $query->whereHas('schoolClass', fn ($q) => $q->where('branch_id', $user->branch_id)),
            default => null,
        };

        return response()->json($query->latest()->get());
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'school_class_id' => ['required', 'exists:school_classes,id'],
            'title' => ['required', 'string', 'max:255'],
            'instructions' => ['nullable', 'string'],
            'points' => ['required', 'integer', 'min:1'],
            'due_at' => ['nullable', 'date'],
            'attachment_url' => ['nullable', 'string', 'max:500'],
            'google_doc_url' => ['nullable', 'url:http,https', 'max:500'],
            'allow_late_submissions' => ['boolean'],
            'notify_students' => ['boolean'],
            'status' => ['in:draft,published'],
        ]);

        $schoolClass = SchoolClass::findOrFail($data['school_class_id']);
        $this->authorizeClassTeacher($request, $schoolClass);

        $assignment = Assignment::create([...$data, 'created_by' => $request->user()->id]);

        if (($assignment->status ?? 'published') === 'published' && ($assignment->notify_students ?? true)) {
            $students = $schoolClass->students()->get(['users.id']);
            foreach ($students as $student) {
                AppNotification::create([
                    'user_id' => $student->id,
                    'type' => 'assignment',
                    'title' => "New assignment: {$assignment->title}",
                    'body' => "Posted in {$schoolClass->name}.",
                    'data' => ['assignment_id' => $assignment->id, 'school_class_id' => $schoolClass->id],
                ]);
            }
        }

        return response()->json($assignment, 201);
    }

    public function submissions(Request $request, Assignment $assignment): JsonResponse
    {
        $this->authorizeClassTeacher($request, $assignment->schoolClass);

        $enrolled = $assignment->schoolClass->students()->get();
        $existing = $assignment->submissions()->with('student')->get()->keyBy('student_id');

        $list = $enrolled->map(function ($student) use ($existing) {
            return $existing->get($student->id) ?? [
                'student_id' => $student->id,
                'student' => $student,
                'status' => 'missing',
                'score' => null,
            ];
        })->values();

        return response()->json($list);
    }

    public function submitWork(Request $request, Assignment $assignment): JsonResponse
    {
        $user = $request->user();

        if ($assignment->status !== 'published') {
            return response()->json(['message' => 'This assignment is not open for submissions.'], 422);
        }

        if (! $assignment->schoolClass->students()->where('users.id', $user->id)->exists()) {
            return response()->json(['message' => 'You are not enrolled in this class.'], 403);
        }

        $isLate = $assignment->due_at && now()->greaterThan($assignment->due_at);
        if ($isLate && ! $assignment->allow_late_submissions) {
            return response()->json(['message' => 'Late submissions are not allowed for this assignment.'], 422);
        }

        $data = $request->validate([
            'file_url' => ['nullable', 'string', 'max:500'],
            'google_doc_url' => ['nullable', 'url:http,https', 'max:500'],
            'note_to_teacher' => ['nullable', 'string'],
        ]);

        if (empty($data['file_url']) && empty($data['google_doc_url'])) {
            return response()->json(['message' => 'Attach a file or provide a Google Doc link.'], 422);
        }

        $submission = Submission::updateOrCreate(
            ['assignment_id' => $assignment->id, 'student_id' => $user->id],
            [
                ...$data,
                'status' => $isLate ? 'late' : 'turned_in',
                'submitted_at' => now(),
            ]
        );

        return response()->json($submission);
    }

    public function unsubmitWork(Request $request, Assignment $assignment): JsonResponse
    {
        $submission = Submission::where('assignment_id', $assignment->id)
            ->where('student_id', $request->user()->id)
            ->first();

        if (! $submission) {
            return response()->json(['message' => 'No submission found.'], 404);
        }

        if ($submission->status === 'graded') {
            return response()->json(['message' => 'Graded submissions cannot be withdrawn.'], 422);
        }

        $submission->delete();

        return response()->json(['message' => 'Submission withdrawn.']);
    }

    public function gradeSubmission(Request $request, Submission $submission): JsonResponse
    {
        $assignment = $submission->assignment()->with('schoolClass')->firstOrFail();
        $this->authorizeClassTeacher($request, $assignment->schoolClass);

        $data = $request->validate([
            'score' => ['required', 'numeric', 'min:0', 'max:' . $assignment->points],
            'feedback' => ['nullable', 'string'],
        ]);

        $submission->update([
            'score' => $data['score'],
            'feedback' => $data['feedback'] ?? null,
            'status' => 'graded',
            'graded_at' => now(),
        ]);

        AppNotification::create([
            'user_id' => $submission->student_id,
            'type' => 'grade',
            'title' => "Graded: {$assignment->title}",
            'body' => "Score: {$data['score']} / {$assignment->points}",
            'data' => ['assignment_id' => $assignment->id, 'submission_id' => $submission->id],
        ]);

        return response()->json($submission);
    }

    public function remindMissing(Request $request, Assignment $assignment): JsonResponse
    {
        $this->authorizeClassTeacher($request, $assignment->schoolClass);

        $submittedIds = $assignment->submissions()
            ->whereIn('status', ['turned_in', 'late', 'graded'])
            ->pluck('student_id');
        $missingStudents = $assignment->schoolClass->students()->whereNotIn('users.id', $submittedIds)->get();

        foreach ($missingStudents as $student) {
            AppNotification::create([
                'user_id' => $student->id,
                'type' => 'assignment_reminder',
                'title' => "Reminder: {$assignment->title}",
                'body' => 'Your assignment submission is still missing.',
                'data' => ['assignment_id' => $assignment->id],
            ]);
        }

        return response()->json(['reminded_count' => $missingStudents->count()]);
    }

    public function gradeReport(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $this->authorizeClassTeacher($request, $schoolClass);

        $students = $schoolClass->students()->get()->map(function ($student) use ($schoolClass) {
            $submissions = Submission::with('assignment:id,points,school_class_id')
                ->where('student_id', $student->id)
                ->whereHas('assignment', fn ($q) => $q->where('school_class_id', $schoolClass->id))
                ->whereNotNull('score')
                ->get();

            $totalEarned = (float) $submissions->sum('score');
            $totalPossible = (float) $submissions->sum(fn ($s) => $s->assignment?->points ?? 0);
            $gradePercent = $totalPossible > 0 ? round(($totalEarned / $totalPossible) * 100, 1) : null;

            $records = $student->attendanceRecords()->where('school_class_id', $schoolClass->id)->get();
            $attRate = $records->count() > 0
                ? round(($records->whereIn('status', ['present', 'late'])->count() / $records->count()) * 100)
                : 100;

            return [
                'student_id' => $student->id,
                'name' => $student->name,
                'grade_percent' => $gradePercent,
                'attendance_percent' => $attRate,
            ];
        });

        return response()->json($students);
    }
}
