<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Approval;
use App\Models\AttendanceRecord;
use App\Models\Branch;
use App\Models\SchoolClass;
use App\Models\Submission;
use App\Models\User;
use App\Services\BranchPermissions;
use App\Support\SchoolTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    public function index(Request $request, BranchPermissions $permissions): JsonResponse
    {
        $user = $request->user();
        $wholeSchool = $permissions->allows($user, 'view_school_dashboard', viewOnly: true);
        abort_unless($wholeSchool || $permissions->allows($user, 'view_branch_dashboard', viewOnly: true), 403, 'The School Director has not given your branch this permission.');
        $branchId = $wholeSchool ? $request->query('branch_id') : $user->branch_id;
        // Requests stay private to the branch, even for a manager who sees school-wide figures.
        $requestsBranchId = $user->role === 'branch_manager' ? $user->branch_id : $branchId;

        $studentsQuery = User::where('role', 'student')->when($branchId, fn ($q) => $q->where('branch_id', $branchId));
        $teachersQuery = User::where('role', 'teacher')->when($branchId, fn ($q) => $q->where('branch_id', $branchId));

        $today = SchoolTime::today();
        $attendanceToday = AttendanceRecord::whereDate('attendance_date', $today)
            ->when($branchId, fn ($q) => $q->whereHas('schoolClass', fn ($c) => $c->where('branch_id', $branchId)))
            ->get();

        $presentCount = $attendanceToday->whereIn('status', ['present', 'late'])->count();
        $attendanceRate = $attendanceToday->count() > 0
            ? round(($presentCount / $attendanceToday->count()) * 100, 1)
            : 0.0;

        $scoredSubmissions = Submission::with('assignment:id,points,school_class_id')
            ->whereNotNull('score')
            ->when($branchId, fn ($q) => $q->whereHas('assignment.schoolClass', fn ($c) => $c->where('branch_id', $branchId)))
            ->get();

        $percentages = $scoredSubmissions
            ->filter(fn ($s) => $s->assignment && $s->assignment->points > 0)
            ->map(fn ($s) => ((float) $s->score / (float) $s->assignment->points) * 100);

        $avgGrade = $percentages->isNotEmpty() ? round((float) $percentages->avg(), 1) : 0.0;

        $pendingApprovals = Approval::with(['branch', 'requester'])
            ->where('status', 'pending')
            ->when($requestsBranchId, fn ($q) => $q->where('branch_id', $requestsBranchId))
            ->latest()
            ->take(5)
            ->get();

        $branches = Branch::when($branchId, fn ($q) => $q->where('id', $branchId))
            ->withCount(['users as students_count' => fn ($q) => $q->where('role', 'student')])
            ->get();

        return response()->json([
            'kpis' => [
                'students' => $studentsQuery->count(),
                'teachers' => $teachersQuery->count(),
                'attendance_today' => $attendanceRate,
                'attendance_target' => 95.0,
                'average_grade' => $avgGrade,
            ],
            'pending_approvals_count' => Approval::where('status', 'pending')
                ->when($requestsBranchId, fn ($q) => $q->where('branch_id', $requestsBranchId))
                ->count(),
            'pending_approvals' => $pendingApprovals,
            'branches' => $branches,
        ]);
    }

    public function search(Request $request, BranchPermissions $permissions): JsonResponse
    {
        $q = trim((string) $request->query('q', ''));
        if ($q === '') {
            return response()->json(['students' => [], 'teachers' => [], 'classes' => []]);
        }

        $user = $request->user();
        $branchId = $user->role === 'branch_manager' ? $user->branch_id : null;
        $pattern = '%'.mb_strtolower($q).'%';
        $canSee = fn (string $key) => $permissions->allows($user, $key, viewOnly: true);

        return response()->json([
            'students' => ! $canSee('manage_students_enrollment') ? [] : User::where('role', 'student')
                ->when($branchId, fn ($query) => $query->where('branch_id', $branchId))
                ->where(fn ($query) => $query
                    ->whereRaw('LOWER(name) LIKE ?', [$pattern])
                    ->orWhereRaw('LOWER(email) LIKE ?', [$pattern]))
                ->take(10)->get(),
            'teachers' => ! $canSee('manage_teachers_staff') ? [] : User::where('role', 'teacher')
                ->when($branchId, fn ($query) => $query->where('branch_id', $branchId))
                ->where(fn ($query) => $query
                    ->whereRaw('LOWER(name) LIKE ?', [$pattern])
                    ->orWhereRaw('LOWER(COALESCE(subject, \'\')) LIKE ?', [$pattern]))
                ->take(10)->get(),
            'classes' => SchoolClass::with('teacher')
                ->when($branchId, fn ($query) => $query->where('branch_id', $branchId))
                ->where(fn ($query) => $query
                    ->whereRaw('LOWER(name) LIKE ?', [$pattern])
                    ->orWhereRaw('LOWER(subject) LIKE ?', [$pattern]))
                ->take(10)->get(),
        ]);
    }
}
