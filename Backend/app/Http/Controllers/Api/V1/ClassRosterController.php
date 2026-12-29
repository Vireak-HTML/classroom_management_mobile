<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\SchoolClass;
use App\Models\User;
use App\Services\Notifier;
use App\Services\SchoolMetrics;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;

/** Student List, Student Detail, Add Students and Classmates screens. */
class ClassRosterController extends Controller
{
    public function __construct(private SchoolMetrics $metrics) {}

    public function index(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $user = $request->user();
        abort_unless($schoolClass->isVisibleTo($user), 403, 'Forbidden for this class.');

        $data = $request->validate([
            'q' => ['nullable', 'string', 'max:100'],
            'sort' => ['nullable', 'in:name_asc,name_desc,grade_desc,grade_asc,attention'],
        ]);

        $students = $schoolClass->students()->orderBy('name')
            ->get(['users.id', 'users.name', 'users.avatar_url', 'users.student_code']);

        // Classmates only see who is in the class, never each other's results.
        if ($user->role === 'student') {
            return response()->json([
                'total' => $students->count(),
                'students' => $this->filterByName($students, $data['q'] ?? null)
                    ->map(fn (User $s) => $s->only(['id', 'name', 'avatar_url']))->values(),
            ]);
        }

        $stats = $this->metrics->forStudents($students->pluck('id'), $schoolClass->id);
        $rows = $students->map(fn (User $s) => [...$s->only(['id', 'name', 'avatar_url', 'student_code']), ...$stats[$s->id]]);
        $grades = $rows->pluck('average_grade')->filter(fn ($grade) => $grade !== null);

        $list = $this->filterByName($rows, $data['q'] ?? null);
        $list = match ($data['sort'] ?? 'name_asc') {
            'name_desc' => $list->reverse(),
            'grade_desc' => $list->sortByDesc(fn ($r) => $r['average_grade'] ?? -1),
            'grade_asc' => $list->sortBy(fn ($r) => $r['average_grade'] ?? INF),
            'attention' => $list->sortBy([
                fn ($a, $b) => ($b['status'] === 'at_risk') <=> ($a['status'] === 'at_risk'),
                fn ($a, $b) => $b['missing_work'] <=> $a['missing_work'],
                fn ($a, $b) => ($a['average_grade'] ?? INF) <=> ($b['average_grade'] ?? INF),
            ]),
            default => $list,
        };

        return response()->json([
            'total' => $rows->count(),
            'summary' => [
                'class_average' => $this->metrics->forClasses([$schoolClass->id])[$schoolClass->id]['average_grade'],
                'highest' => $grades->max(),
                'lowest' => $grades->min(),
            ],
            'students' => $list->values(),
        ]);
    }

    public function show(Request $request, SchoolClass $schoolClass, User $student): JsonResponse
    {
        abort_unless($schoolClass->isManagedBy($request->user()), 403, 'Forbidden for this class.');
        abort_unless($schoolClass->students()->where('users.id', $student->id)->exists(), 404, 'Student not found in this class.');

        $recent = $schoolClass->assignments()
            ->where('status', 'published')
            ->with(['submissions' => fn ($q) => $q->where('student_id', $student->id)])
            ->latest('due_at')->take(10)->get()
            ->map(function ($assignment) {
                $submission = $assignment->submissions->first();

                return [
                    'assignment_id' => $assignment->id,
                    'title' => $assignment->title,
                    'points' => $assignment->points,
                    'due_at' => $assignment->due_at,
                    'status' => $submission?->status ?? ($assignment->due_at?->isPast() ? 'missing' : 'pending'),
                    'score' => $submission?->score,
                    'submitted_at' => $submission?->submitted_at,
                ];
            });

        return response()->json([
            ...$student->only(['id', 'name', 'avatar_url', 'student_code', 'grade_level']),
            'class' => $schoolClass->only(['id', 'name']),
            ...$this->metrics->forStudents([$student->id], $schoolClass->id)[$student->id],
            'recent_work' => $recent,
        ]);
    }

    /** Student joins with the code shown on the teacher's Add Students screen. */
    public function join(Request $request): JsonResponse
    {
        $data = $request->validate(['class_code' => ['required', 'string', 'max:20']]);

        // Codes are displayed as "ABC-123", so accept them with separators and in any case.
        $code = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', $data['class_code']));
        $schoolClass = SchoolClass::where('class_code', $code)->first();

        if (! $schoolClass || $schoolClass->is_archived) {
            return response()->json(['message' => 'No active class matches that code.'], 404);
        }

        $schoolClass->enroll([$request->user()->id]);

        return response()->json($schoolClass->load('teacher:id,name,avatar_url')->loadCount('students'));
    }

    /** Enrolls people who already have a student account and emails the join code to everyone else. */
    public function invite(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        abort_unless($schoolClass->isManagedBy($request->user()), 403, 'You do not have permission to manage this class.');

        $data = $request->validate([
            'emails' => ['required', 'array', 'min:1', 'max:20'],
            'emails.*' => ['required', 'string', 'email', 'max:255'],
        ]);

        $result = $this->enrollByEmail($schoolClass, $data['emails']);
        [$invited, $notEmailed] = $result['not_registered']->partition(fn (string $email) => $this->emailJoinCode($schoolClass, $email));

        return response()->json([
            'message' => 'Invites processed.',
            'enrolled' => $result['enrolled'],
            'invited' => $invited->values(),
            'not_emailed' => $notEmailed->values(),
            'skipped' => $result['skipped'],
        ]);
    }

    /** Returns whether it was sent. A mail problem is logged and must not undo the invites that did work. */
    private function emailJoinCode(SchoolClass $schoolClass, string $email): bool
    {
        return rescue(function () use ($schoolClass, $email) {
            Mail::raw(
                "You have been invited to join {$schoolClass->name} on ClassMaster.\n\n"
                ."Create a student account in the ClassMaster app with this email address, then join with the code {$schoolClass->class_code}.",
                fn ($mail) => $mail->to($email)->subject("Join {$schoolClass->name} on ClassMaster"),
            );

            // Without a mail service, Laravel only writes the email to the server's log.
            return config('mail.default') !== 'log';
        }, false);
    }

    /** CSV with an "email" column (or emails in the first column). Nobody is emailed. */
    public function import(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        abort_unless($schoolClass->isManagedBy($request->user()), 403, 'You do not have permission to manage this class.');
        $request->validate(['file' => ['required', 'file', 'mimes:csv,txt', 'max:1024']]);

        $handle = fopen($request->file('file')->getRealPath(), 'r');
        $column = 0;
        $emails = [];
        for ($line = 0; ($row = fgetcsv($handle, escape: '')) !== false; $line++) {
            if ($line === 0) {
                $header = array_map(fn ($cell) => strtolower(trim((string) $cell, " \t\"\xEF\xBB\xBF")), $row);
                $column = array_search('email', $header, true) ?: 0;
            }
            $email = trim((string) ($row[$column] ?? ''), " \t\xEF\xBB\xBF");
            if (filter_var($email, FILTER_VALIDATE_EMAIL)) {
                $emails[] = $email;
            }
        }
        fclose($handle);

        if ($emails === [] || count($emails) > 500) {
            return response()->json(['message' => 'The file must contain between 1 and 500 email addresses.'], 422);
        }

        return response()->json(['message' => 'Import finished.', ...$this->enrollByEmail($schoolClass, $emails)]);
    }

    private function enrollByEmail(SchoolClass $schoolClass, array $emails): array
    {
        $emails = collect($emails)->map(fn ($email) => mb_strtolower(trim($email)))->unique()->values();
        $users = User::whereIn(DB::raw('LOWER(email)'), $emails)
            ->get(['id', 'name', 'email', 'role', 'branch_id'])
            ->keyBy(fn (User $u) => mb_strtolower($u->email));
        // Like the student list in the portal: nobody from another branch
        $students = $users->filter(fn (User $u) => $u->role === 'student' && ($u->branch_id === null || (int) $u->branch_id === (int) $schoolClass->branch_id));

        $added = $schoolClass->enroll($students->pluck('id')->all());
        app(Notifier::class)->send($added, 'class', "Added to {$schoolClass->name}", 'Your teacher added you to this class.', ['school_class_id' => $schoolClass->id]);

        return [
            'enrolled' => $students->map(fn (User $u) => $u->only(['id', 'name', 'email']))->values(),
            'not_registered' => $emails->reject(fn ($email) => $users->has($email))->values(),
            'skipped' => $users->keys()->diff($students->keys())->values(), // staff, or from another branch
        ];
    }

    private function filterByName($rows, ?string $q)
    {
        return $q ? $rows->filter(fn ($row) => str_contains(mb_strtolower($row['name']), mb_strtolower($q))) : $rows;
    }
}
