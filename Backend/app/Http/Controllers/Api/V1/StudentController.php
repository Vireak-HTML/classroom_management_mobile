<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Term;
use App\Models\User;
use App\Services\SchoolMetrics;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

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

    private function generateUniqueStudentCode(): string
    {
        do {
            $code = (string) random_int(10000, 99999);
        } while (User::where('student_code', $code)->exists());

        return $code;
    }

    public function index(Request $request, SchoolMetrics $metrics): JsonResponse
    {
        $user = $request->user();
        $students = User::with('branch')
            ->where('role', 'student')
            ->when($user->role === 'branch_manager', fn ($q) => $q->where('branch_id', $user->branch_id))
            ->when($request->query('branch_id'), fn ($q, $b) => $q->where('branch_id', $b))
            ->when($request->query('grade_level'), fn ($q, $g) => $q->where('grade_level', $g))
            ->get();

        $stats = $metrics->forStudents($students->pluck('id'));

        return response()->json($students->map(fn (User $s) => [...$s->toArray(), ...$stats[$s->id]]));
    }

    /** KPI tiles on the Students screen. */
    public function summary(Request $request, SchoolMetrics $metrics): JsonResponse
    {
        $user = $request->user();
        $branchId = $user->role === 'branch_manager' ? $user->branch_id : $request->query('branch_id');
        $students = User::where('role', 'student')->when($branchId, fn ($q) => $q->where('branch_id', $branchId))->get(['id', 'created_at']);

        $today = now()->toDateString();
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

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'first_name' => ['required', 'string', 'max:100'],
            'last_name' => ['required', 'string', 'max:100'],
            'grade_level' => ['required', 'string', 'max:50'],
            'branch_id' => ['required', 'exists:branches,id'],
            'guardian_email' => ['nullable', 'email'],
            'guardian_phone' => ['nullable', 'string', 'max:40'],
            'email' => ['nullable', 'email', 'unique:users,email'],
        ]);

        if ($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $data['branch_id']) {
            return response()->json(['message' => 'You can only add students to your own branch.'], 403);
        }

        $studentCode = $this->generateUniqueStudentCode();
        $safeFirst = Str::slug($data['first_name'], '') ?: 'student';
        $safeLast = Str::slug($data['last_name'], '') ?: 'user';
        $email = $data['email'] ?? strtolower("{$safeFirst}.{$safeLast}.{$studentCode}@student.school.edu");

        $student = User::create([
            'name' => trim($data['first_name'] . ' ' . $data['last_name']),
            'first_name' => $data['first_name'],
            'last_name' => $data['last_name'],
            'email' => $email,
            'password' => Str::random(24),
            'role' => 'student',
            'student_code' => $studentCode,
            'grade_level' => $data['grade_level'],
            'branch_id' => $data['branch_id'],
            'guardian_email' => $data['guardian_email'] ?? null,
            'guardian_phone' => $data['guardian_phone'] ?? null,
        ]);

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

    public function update(Request $request, User $student): JsonResponse
    {
        $this->authorizeStudentAccess($request, $student);
        $user = $request->user();

        $data = $request->validate([
            'first_name' => ['sometimes', 'string', 'max:100'],
            'last_name' => ['sometimes', 'string', 'max:100'],
            'grade_level' => ['sometimes', 'string', 'max:50'],
            'branch_id' => ['sometimes', 'exists:branches,id'],
            'guardian_email' => ['nullable', 'email'],
            'guardian_phone' => ['nullable', 'string', 'max:40'],
        ]);

        if ($user->role === 'branch_manager' && isset($data['branch_id']) && (int) $data['branch_id'] !== (int) $user->branch_id) {
            return response()->json(['message' => 'You cannot transfer students to another branch.'], 403);
        }

        if (isset($data['first_name']) || isset($data['last_name'])) {
            $data['name'] = trim(($data['first_name'] ?? $student->first_name) . ' ' . ($data['last_name'] ?? $student->last_name));
        }

        $student->update($data);

        return response()->json($student->load('branch'));
    }

    public function destroy(Request $request, User $student): JsonResponse
    {
        $this->authorizeStudentAccess($request, $student);
        $student->delete();

        return response()->json(['message' => 'Student removed.']);
    }
}
