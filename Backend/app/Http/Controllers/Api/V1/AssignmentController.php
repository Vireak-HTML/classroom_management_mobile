<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Assignment;
use App\Models\SchoolClass;
use App\Models\Submission;
use App\Models\User;
use App\Services\Notifier;
use App\Services\SchoolMetrics;
use App\Support\Csv;
use App\Support\FileLink;
use App\Support\SchoolTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\StreamedResponse;

class AssignmentController extends Controller
{
    public function __construct(private Notifier $notifier) {}

    private function authorizeClassTeacher(Request $request, SchoolClass $schoolClass): void
    {
        if ((int) $schoolClass->teacher_id !== (int) $request->user()->id) {
            abort(403, 'Only the class teacher can perform this action.');
        }
    }

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $classId = $request->validate(['school_class_id' => ['nullable', 'integer']])['school_class_id'] ?? null;

        $query = Assignment::with('schoolClass')
            ->when($classId, fn ($q) => $q->where('school_class_id', $classId));

        match ($user->role) {
            'teacher' => $query->whereHas('schoolClass', fn ($q) => $q->where('teacher_id', $user->id)),
            'student' => $query
                ->where('status', 'published')
                ->whereHas('schoolClass.students', fn ($q) => $q->where('users.id', $user->id))
                ->with(['submissions' => fn ($q) => $q->where('student_id', $user->id)]),
            'branch_manager' => $query->whereHas('schoolClass', fn ($q) => $q->where('branch_id', $user->branch_id)),
            'staff' => $query->whereRaw('1 = 0'),
            default => null,
        };

        if ($user->role === 'student') {
            $assignments = $query->latest()->get();
            $assignments->where('schoolClass.show_grades_to_students', false)
                ->each(fn ($assignment) => $assignment->submissions->each(fn ($s) => $this->hideGrades($s)));

            return response()->json($assignments);
        }

        // "18/24 turned in" on the assignment cards
        return response()->json($query
            ->with(['schoolClass' => fn ($q) => $q->withCount('students')])
            ->withCount([
                'submissions as turned_in_count' => fn ($q) => $q->whereIn('status', ['turned_in', 'late', 'graded']),
                'submissions as to_grade_count' => fn ($q) => $q->whereIn('status', ['turned_in', 'late']),
            ])
            ->latest()->get());
    }

    /** Counters on the teacher's Assignments and Account screens. */
    public function summary(Request $request): JsonResponse
    {
        $own = fn ($q) => $q->where('teacher_id', $request->user()->id);
        $assignments = fn () => Assignment::whereHas('schoolClass', $own);
        $submissions = fn () => Submission::whereHas('assignment.schoolClass', $own);

        return response()->json([
            'to_grade' => $submissions()->whereIn('status', ['turned_in', 'late'])->count(),
            'graded' => $submissions()->where('status', 'graded')->count(),
            'graded_this_week' => $submissions()->where('status', 'graded')->where('graded_at', '>=', SchoolTime::now()->startOfWeek()->utc())->count(),
            'due_today' => $assignments()->where('status', 'published')->whereBetween('due_at', [SchoolTime::startOf(SchoolTime::today()), SchoolTime::endOf(SchoolTime::today())])->count(),
            'drafts' => $assignments()->where('status', 'draft')->count(),
        ]);
    }

    public function show(Request $request, Assignment $assignment): JsonResponse
    {
        $user = $request->user();
        $schoolClass = $assignment->schoolClass;
        abort_unless($schoolClass->isVisibleTo($user), 403, 'Forbidden for this assignment.');

        if ($user->role === 'student') {
            abort_if($assignment->status !== 'published', 404, 'Assignment not found.');
            $assignment->load(['submissions' => fn ($q) => $q->where('student_id', $user->id)]);
            if (! $schoolClass->show_grades_to_students) {
                $assignment->submissions->each(fn ($s) => $this->hideGrades($s));
            }
        }

        return response()->json($assignment);
    }

    /** Edits an assignment or publishes a draft. */
    public function update(Request $request, Assignment $assignment): JsonResponse
    {
        $this->authorizeClassTeacher($request, $assignment->schoolClass);
        $data = $request->validate([
            'title' => ['sometimes', 'string', 'max:255'],
            'instructions' => ['nullable', 'string', 'max:20000'],
            'points' => ['sometimes', 'integer', 'between:1,9999'],
            'due_at' => ['nullable', 'date'],
            'attachment_url' => ['nullable', ...FileLink::rules($request->user(), $assignment->getRawOriginal('attachment_url'))],
            'google_doc_url' => ['nullable', 'url:http,https', 'max:255'],
            'allow_late_submissions' => ['sometimes', 'boolean'],
            'notify_students' => ['sometimes', 'boolean'],
            'status' => ['sometimes', 'in:draft,published'],
        ]);

        $wasDraft = $assignment->status === 'draft';
        if (! $wasDraft && ($data['status'] ?? null) === 'draft' && $assignment->submissions()->exists()) {
            return response()->json(['message' => 'Students have already submitted work, so this cannot go back to a draft.'], 422);
        }
        if (isset($data['points']) && $assignment->submissions()->where('score', '>', $data['points'])->exists()) {
            return response()->json(['message' => 'Points cannot be lower than a score already given.'], 422);
        }

        $assignment->fill($data);
        if ($assignment->isDirty('due_at')) {
            $assignment->due_reminder_sent_at = null; // a new due date gets its own reminder
        }
        $assignment->save();
        if ($wasDraft) {
            $this->notifyPublished($assignment, $assignment->schoolClass);
        }

        return response()->json($assignment);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'school_class_id' => ['required', 'integer', 'exists:school_classes,id'],
            'title' => ['required', 'string', 'max:255'],
            'instructions' => ['nullable', 'string', 'max:20000'],
            'points' => ['required', 'integer', 'between:1,9999'],
            'due_at' => ['nullable', 'date'],
            'attachment_url' => ['nullable', ...FileLink::rules($request->user())],
            'google_doc_url' => ['nullable', 'url:http,https', 'max:255'],
            'allow_late_submissions' => ['boolean'],
            'notify_students' => ['boolean'],
            'status' => ['in:draft,published'],
        ]);

        $schoolClass = SchoolClass::findOrFail($data['school_class_id']);
        $this->authorizeClassTeacher($request, $schoolClass);

        // Unset switches fall back to the class settings.
        $assignment = Assignment::create([
            'allow_late_submissions' => $schoolClass->allow_late_submissions,
            'notify_students' => $schoolClass->notify_on_assignments,
            'status' => 'published',
            ...$data,
            'created_by' => $request->user()->id,
        ]);

        $this->notifyPublished($assignment, $schoolClass);

        return response()->json($assignment, 201);
    }

    public function submissions(Request $request, Assignment $assignment): JsonResponse
    {
        $this->authorizeClassTeacher($request, $assignment->schoolClass);

        $enrolled = $assignment->schoolClass->students()->get(User::IN_CLASS);
        $existing = $assignment->submissions()->with(['student' => fn ($q) => $q->select(User::IN_CLASS)])->get()->keyBy('student_id');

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

        // Would undo the grade, and then the work could be withdrawn together with its score.
        if ($assignment->submissions()->where('student_id', $user->id)->where('status', 'graded')->exists()) {
            return response()->json(['message' => 'This work has already been graded.'], 422);
        }

        $isLate = $assignment->due_at && now()->greaterThan($assignment->due_at);
        if ($isLate && ! $assignment->allow_late_submissions) {
            return response()->json(['message' => 'Late submissions are not allowed for this assignment.'], 422);
        }

        $data = $request->validate([
            'file_url' => ['nullable', ...FileLink::rules($user, $assignment->submissions()->where('student_id', $user->id)->first()?->getRawOriginal('file_url'))],
            'google_doc_url' => ['nullable', 'url:http,https', 'max:255'],
            'note_to_teacher' => ['nullable', 'string', 'max:5000'],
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

        return response()->json($assignment->schoolClass->show_grades_to_students ? $submission : $this->hideGrades($submission));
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
            'score' => ['required', 'numeric', 'min:0', 'max:'.$assignment->points],
            'feedback' => ['nullable', 'string', 'max:5000'],
        ]);

        $submission->update([
            'score' => $data['score'],
            'feedback' => $data['feedback'] ?? null,
            'status' => 'graded',
            'graded_at' => now(),
        ]);

        $this->notifier->send([$submission->student_id], 'grade', "Graded: {$assignment->title}",
            $assignment->schoolClass->show_grades_to_students ? "Score: {$data['score']} / {$assignment->points}" : 'Your work has been graded.',
            ['assignment_id' => $assignment->id, 'submission_id' => $submission->id]);

        return response()->json($submission);
    }

    public function remindMissing(Request $request, Assignment $assignment): JsonResponse
    {
        $this->authorizeClassTeacher($request, $assignment->schoolClass);

        $submittedIds = $assignment->submissions()
            ->whereIn('status', ['turned_in', 'late', 'graded'])
            ->pluck('student_id');
        $missing = $assignment->schoolClass->students()->whereNotIn('users.id', $submittedIds)->pluck('users.id');
        // Sent by the teacher, so it is not switched off by the automatic reminders setting.
        $count = $this->notifier->send($missing, 'assignment_missing', "Reminder: {$assignment->title}",
            'Your assignment submission is still missing.', ['assignment_id' => $assignment->id]);

        return response()->json(['reminded_count' => $count]);
    }

    public function gradeReport(Request $request, SchoolClass $schoolClass, SchoolMetrics $metrics): JsonResponse
    {
        $this->authorizeClassTeacher($request, $schoolClass);

        return response()->json($this->gradeReportRows($schoolClass, $metrics));
    }

    /** Export Grades sheet. */
    public function exportGradeReport(Request $request, SchoolClass $schoolClass, SchoolMetrics $metrics): JsonResponse|StreamedResponse
    {
        $this->authorizeClassTeacher($request, $schoolClass);
        $data = $request->validate([
            'format' => ['required', 'in:pdf,xlsx,csv'],
            'include_attendance' => ['nullable', 'boolean'],
        ]);

        if ($data['format'] !== 'csv') {
            return response()->json(['message' => 'Only CSV export is available right now.'], 422);
        }

        $columns = ['student_id', 'name', 'grade_percent'];
        if ($request->boolean('include_attendance', true)) {
            $columns[] = 'attendance_percent';
        }

        return Csv::download(Str::slug($schoolClass->name).'-grades.csv', $columns, $this->gradeReportRows($schoolClass, $metrics));
    }

    private function gradeReportRows(SchoolClass $schoolClass, SchoolMetrics $metrics): Collection
    {
        $students = $schoolClass->students()->orderBy('name')->get(['users.id', 'users.name']);
        $stats = $metrics->forStudents($students->pluck('id'), $schoolClass->id);

        return $students->map(fn ($student) => [
            'student_id' => $student->id,
            'name' => $student->name,
            'grade_percent' => $stats[$student->id]['average_grade'],
            'attendance_percent' => $stats[$student->id]['attendance_rate'],
        ]);
    }

    private function notifyPublished(Assignment $assignment, SchoolClass $schoolClass): void
    {
        if ($assignment->status !== 'published' || ! $assignment->notify_students) {
            return;
        }

        $this->notifier->send($schoolClass->students()->pluck('users.id'), 'assignment', "New assignment: {$assignment->title}",
            "Posted in {$schoolClass->name}.", ['assignment_id' => $assignment->id, 'school_class_id' => $schoolClass->id]);
    }

    /** Respects the "Show grades to students" class setting. */
    private function hideGrades(Submission $submission): Submission
    {
        return $submission->makeHidden(['score', 'feedback']);
    }
}
