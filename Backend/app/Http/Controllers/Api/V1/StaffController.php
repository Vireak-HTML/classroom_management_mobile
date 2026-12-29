<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Announcement;
use App\Models\Approval;
use App\Models\Assignment;
use App\Models\AttendanceRecord;
use App\Models\User;
use App\Services\BranchPermissions;
use App\Services\FirebaseAccounts;
use App\Services\Invites;
use App\Services\SchoolMetrics;
use App\Services\SchoolPassword;
use App\Services\TwoStep;
use App\Support\NewPassword;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class StaffController extends Controller
{
    private const STAFF_ROLES = ['teacher', 'branch_manager', 'staff'];

    private function authorizeStaffAccess(Request $request, User $staff): void
    {
        if (! in_array($staff->role, self::STAFF_ROLES, true)) {
            abort(404, 'Staff member not found.');
        }

        $user = $request->user();
        if ($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $staff->branch_id) {
            abort(403, 'Forbidden for this branch.');
        }
    }

    public function index(Request $request): JsonResponse
    {
        $branchId = $this->branchFilter($request);
        $staff = User::with('branch')->withCount('teachingClasses as classes_count')->withOnLeave()
            ->whereIn('role', self::STAFF_ROLES)
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->get();

        return response()->json($staff);
    }

    /**
     * Adding someone needs the "Hire new teachers" permission, or an approved hire request,
     * which can be used once.
     */
    public function store(Request $request, BranchPermissions $permissions, FirebaseAccounts $firebase, Invites $invites): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', ...User::emailRules()],
            'password' => NewPassword::rules(), // handed over by the school; they can change it later
            'branch_id' => ['required', 'integer', 'exists:branches,id'],
            'role' => ['required', Rule::in(self::STAFF_ROLES)],
            'subject' => ['nullable', 'string', 'max:120'],
            'start_date' => ['nullable', 'date'],
            'approval_id' => ['nullable', 'integer'],
        ]);
        $approval = Approval::openFor('hire', $data['approval_id'] ?? null, (int) $data['branch_id']);
        unset($data['approval_id']);

        if ($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $data['branch_id']) {
            return response()->json(['message' => 'You can only add staff to your own branch.'], 403);
        }

        if ($user->role === 'branch_manager' && $data['role'] === 'branch_manager') {
            return response()->json(['message' => 'Only a School Director can create a Branch Manager.'], 403);
        }

        if (! $approval && ! $permissions->allows($user, 'hire_new_teachers')) {
            return response()->json(['message' => 'Send a hire request first. You can add the person once the School Director approves it.'], 403);
        }

        $staff = DB::transaction(function () use ($data, $approval, $firebase) {
            abort_if($approval && ! $approval->use(), 422, 'This request was already used.');

            return $firebase->addForSchool($data);
        });
        $invites->welcome($staff);

        return response()->json($staff->load('branch'), 201);
    }

    public function show(Request $request, User $staff, SchoolMetrics $metrics): JsonResponse
    {
        $this->authorizeStaffAccess($request, $staff);

        $staff = User::with([
            'branch',
            'teachingClasses' => fn ($q) => $q->withCount('students'),
            'leaveRequests' => fn ($q) => $q->with('requester:id,name')->latest(),
        ])->withOnLeave()->findOrFail($staff->id);

        $stats = $metrics->forClasses($staff->teachingClasses->pluck('id'));
        $staff->teachingClasses->each(fn ($class) => $class->forceFill($stats[$class->id]));

        return response()->json($staff);
    }

    public function update(Request $request, User $staff): JsonResponse
    {
        $this->authorizeStaffAccess($request, $staff);
        $user = $request->user();
        abort_if($user->role === 'branch_manager' && $staff->role === 'branch_manager' && ! $staff->is($user), 403, 'Only a School Director can change a Branch Manager.');

        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:255'],
            'branch_id' => ['sometimes', 'integer', 'exists:branches,id'],
            'role' => ['sometimes', Rule::in(self::STAFF_ROLES)],
            'subject' => ['nullable', 'string', 'max:120'],
            'start_date' => ['nullable', 'date'],
        ]);

        if ($user->role === 'branch_manager') {
            if (isset($data['branch_id']) && (int) $data['branch_id'] !== (int) $user->branch_id) {
                return response()->json(['message' => 'You cannot move staff to another branch.'], 403);
            }
            if (isset($data['role']) && $data['role'] === 'branch_manager' && $staff->role !== 'branch_manager') {
                return response()->json(['message' => 'Only a School Director can assign the Branch Manager role.'], 403);
            }
            abort_if($staff->is($user) && ($data['role'] ?? $user->role) !== $user->role, 403, 'You cannot change your own role.');
        }

        $staff->update($data);

        return response()->json($staff->load('branch'));
    }

    public function setPassword(Request $request, User $staff, SchoolPassword $password): JsonResponse
    {
        $this->authorizeStaffAccess($request, $staff);
        abort_if($request->user()->role === 'branch_manager' && $staff->role === 'branch_manager' && ! $staff->is($request->user()), 403, 'Only a School Director can change a Branch Manager.');

        return $password->respond($request, $staff);
    }

    /** For a manager who lost their phone and backup codes. They set it up again at their next sign-in. */
    public function resetTwoStep(Request $request, User $staff, TwoStep $twoStep): JsonResponse
    {
        $this->authorizeStaffAccess($request, $staff);
        $twoStep->turnOff($staff);
        $staff->tokens()->delete();

        return response()->json(['message' => 'Two-step verification was reset.']);
    }

    /**
     * For someone who no longer works here. A colleague takes over their classes, and what they recorded
     * for the school goes to whoever deletes the account. Otherwise the database would delete it all with
     * the account, including the grades and attendance of students.
     */
    public function destroy(Request $request, User $staff): JsonResponse
    {
        $this->authorizeStaffAccess($request, $staff);
        $user = $request->user();
        abort_if($staff->is($user), 422, 'You cannot remove your own account.');
        abort_if($user->role === 'branch_manager' && $staff->role === 'branch_manager', 403, 'Only a School Director can remove a Branch Manager.');
        $newTeacherId = $request->validate([
            'new_teacher_id' => ['nullable', 'integer', Rule::notIn([$staff->id]), Rule::exists('users', 'id')->where('role', 'teacher')->where('branch_id', $staff->branch_id)],
        ], [
            'new_teacher_id.*' => 'Choose another teacher of the same branch.',
        ])['new_teacher_id'] ?? null;

        DB::transaction(function () use ($staff, $user, $newTeacherId) {
            User::whereKey($staff->id)->lockForUpdate()->first(); // nothing new is recorded under their name meanwhile
            if ($newTeacherId) {
                $staff->teachingClasses()->update(['teacher_id' => $newTeacherId]);
            }
            abort_if($staff->teachingClasses()->exists(), 422, 'Choose who takes over this person’s classes.');

            foreach ([Assignment::class => 'created_by', AttendanceRecord::class => 'marked_by', Announcement::class => 'created_by', Approval::class => 'requested_by'] as $model => $column) {
                $model::where($column, $staff->id)->toBase()->update([$column => $user->id]);
            }
            $staff->tokens()->delete();
            $staff->delete();
        });

        return response()->json(['message' => 'Staff member removed.']);
    }

    public function invite(Request $request, User $staff, Invites $invites): JsonResponse
    {
        $this->authorizeStaffAccess($request, $staff);

        return $invites->respond($staff);
    }
}
