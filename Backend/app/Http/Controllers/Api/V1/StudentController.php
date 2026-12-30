<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\FeeInvoice;
use App\Models\StudyGroup;
use App\Models\Term;
use App\Models\User;
use App\Services\FirebaseAccounts;
use App\Services\Invites;
use App\Services\SchoolMetrics;
use App\Services\SchoolPassword;
use App\Support\NewPassword;
use App\Support\SchoolTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Throwable;

class StudentController extends Controller
{
    private function authorizeStudentAccess(Request $request, User $student): void
    {
        if ($student->role !== 'student') {
            abort(404, 'Student not found.');
        }

        $user = $request->user();
        if ($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $student->branch_id) {
            abort(403, 'Forbidden for this branch.');
        }
    }

    public function index(Request $request, SchoolMetrics $metrics): JsonResponse
    {
        $branchId = $this->branchFilter($request);
        $grade = $request->validate(['grade_level' => ['nullable', 'string', 'max:50']])['grade_level'] ?? null;
        $students = User::with('branch')
            ->where('role', 'student')
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->when($grade, fn ($q) => $q->where('grade_level', $grade))
            ->get();

        $stats = $metrics->forStudents($students->pluck('id'));

        return response()->json($students->map(fn (User $s) => [...$s->toArray(), ...$stats[$s->id]]));
    }

    /** KPI tiles on the Students screen. */
    public function summary(Request $request, SchoolMetrics $metrics): JsonResponse
    {
        $branchId = $this->branchFilter($request);
        $students = User::where('role', 'student')->when($branchId, fn ($q) => $q->where('branch_id', $branchId))->get(['id', 'created_at']);

        $today = SchoolTime::today();
        $term = Term::whereDate('starts_at', '<=', $today)->whereDate('ends_at', '>=', $today)->first()
            ?? Term::where('status', 'active')->first();
        $stats = collect($metrics->forStudents($students->pluck('id')));
        $grades = $stats->pluck('average_grade')->filter(fn ($grade) => $grade !== null);

        return response()->json([
            'enrolled' => $students->count(),
            'new_this_term' => $term ? $students->filter(fn ($s) => $s->created_at?->gte($term->starts_at))->count() : 0,
            'attendance_concerns' => $stats->filter(fn ($s) => $s['attendance_rate'] !== null && $s['attendance_rate'] < SchoolMetrics::ATTENDANCE_CONCERN)->count(),
            'average_grade' => $grades->isNotEmpty() ? round($grades->avg(), 1) : null,
        ]);
    }

    public function store(Request $request, FirebaseAccounts $firebase, Invites $invites): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'first_name' => ['required', 'string', 'max:100'],
            'last_name' => ['required', 'string', 'max:100'],
            'grade_level' => ['required', 'string', 'max:50'],
            'branch_id' => ['required', 'integer', 'exists:branches,id'],
            'guardian_email' => ['nullable', 'email', 'max:255'],
            'guardian_phone' => ['nullable', 'string', 'max:40'],
            'email' => ['nullable', ...User::emailRules()],
            'password' => NewPassword::rules(), // handed over by the school; they can change it later
        ]);

        if ($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $data['branch_id']) {
            return response()->json(['message' => 'You can only add students to your own branch.'], 403);
        }

        $studentCode = User::newStudentCode();
        $email = $data['email'] ?? strtolower($studentCode).User::PLACEHOLDER_DOMAIN;

        $student = $firebase->addForSchool([
            'name' => trim($data['first_name'].' '.$data['last_name']),
            'first_name' => $data['first_name'],
            'last_name' => $data['last_name'],
            'email' => $email,
            'password' => $data['password'],
            'role' => 'student',
            'student_code' => $studentCode,
            'grade_level' => $data['grade_level'],
            'branch_id' => $data['branch_id'],
            'guardian_email' => $data['guardian_email'] ?? null,
            'guardian_phone' => $data['guardian_phone'] ?? null,
        ]);
        $invites->welcome($student);

        return response()->json($student->load('branch'), 201);
    }

    public function show(Request $request, User $student, SchoolMetrics $metrics): JsonResponse
    {
        $this->authorizeStudentAccess($request, $student);

        return response()->json([
            ...$student->load(['branch', 'enrolledClasses', 'submissions', 'attendanceRecords'])->toArray(),
            ...$metrics->forStudents([$student->id])[$student->id],
            'grades_by_subject' => $metrics->subjectAverages(studentId: $student->id)
                ->map(fn ($row) => ['subject' => $row->subject, 'average' => $row->average]),
        ]);
    }

    public function update(Request $request, User $student, Invites $invites): JsonResponse
    {
        $this->authorizeStudentAccess($request, $student);
        $user = $request->user();

        $data = $request->validate([
            'first_name' => ['sometimes', 'string', 'max:100'],
            'last_name' => ['sometimes', 'string', 'max:100'],
            'grade_level' => ['sometimes', 'string', 'max:50'],
            'branch_id' => ['sometimes', 'integer', 'exists:branches,id'],
            'guardian_email' => ['nullable', 'email', 'max:255'],
            'guardian_phone' => ['nullable', 'string', 'max:40'],
            'email' => ['sometimes', 'nullable', ...($request->input('email') === $student->email ? [] : User::emailRules($student))],
        ]);
        if (array_key_exists('email', $data)) {
            // Once someone has signed in, only they may change the email they sign in with.
            abort_if($student->email_verified_at && $data['email'] && $data['email'] !== $student->email, 422, 'This student already uses their account, so only they can change the email.');
            if (! $data['email'] || $student->email_verified_at) {
                unset($data['email']);
            }
        }

        if ($user->role === 'branch_manager' && isset($data['branch_id']) && (int) $data['branch_id'] !== (int) $user->branch_id) {
            return response()->json(['message' => 'You cannot transfer students to another branch.'], 403);
        }

        if (isset($data['first_name']) || isset($data['last_name'])) {
            $data['name'] = trim(($data['first_name'] ?? $student->first_name).' '.($data['last_name'] ?? $student->last_name));
        }

        $student->update($data);
        if ($student->wasChanged('email')) {
            $invites->welcome($student);
        }

        return response()->json($student->load('branch'));
    }

    /** The database deletes their grades, attendance, submitted work and messages with the account. Their files go too. */
    public function destroy(Request $request, User $student): JsonResponse
    {
        $this->authorizeStudentAccess($request, $student);

        DB::transaction(function () use ($student) {
            User::whereKey($student->id)->lockForUpdate()->first(); // no invoice is added meanwhile
            // Removing the student would also delete their invoices and payments, and change the school's income.
            abort_if(FeeInvoice::where('student_id', $student->id)->exists(), 422, 'This student has invoices, so they cannot be removed.');

            // A study group they started goes on with the others.
            foreach (StudyGroup::where('created_by', $student->id)->get() as $group) {
                $next = $group->members()->whereKeyNot($student->id)->first();
                $next && $group->update(['created_by' => $next->id]);
            }
            $student->tokens()->delete();
            $student->delete();
            $this->deleteFiles($student); // last, because it can't be undone
        });

        return response()->json(['message' => 'Student removed.']);
    }

    /** Their photo and everything they uploaded. If that fails, the student stays and can be deleted again. */
    private function deleteFiles(User $student): void
    {
        $storage = Storage::disk(config('filesystems.uploads'))->getDriver(); // unlike the disk, it says what went wrong
        try {
            $storage->deleteDirectory("uploads/{$student->id}");
            $storage->deleteDirectory("avatars/{$student->id}");
        } catch (Throwable $e) {
            report($e);
            abort(503, 'The files of this student can’t be deleted right now, so the student was not removed. Try again in a moment.');
        }
    }

    public function setPassword(Request $request, User $student, SchoolPassword $password): JsonResponse
    {
        $this->authorizeStudentAccess($request, $student);

        return $password->respond($request, $student);
    }

    public function invite(Request $request, User $student, Invites $invites): JsonResponse
    {
        $this->authorizeStudentAccess($request, $student);

        return $invites->respond($student);
    }
}
