<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\SchoolMetrics;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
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
        $user = $request->user();
        $staff = User::with('branch')->withCount('teachingClasses as classes_count')->withOnLeave()
            ->whereIn('role', self::STAFF_ROLES)
            ->when($user->role === 'branch_manager', fn ($q) => $q->where('branch_id', $user->branch_id))
            ->when($request->query('branch_id'), fn ($q, $b) => $q->where('branch_id', $b))
            ->get();

        return response()->json($staff);
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'unique:users,email'],
            'branch_id' => ['required', 'exists:branches,id'],
            'role' => ['required', Rule::in(self::STAFF_ROLES)],
            'subject' => ['nullable', 'string', 'max:120'],
            'start_date' => ['nullable', 'date'],
        ]);

        if ($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $data['branch_id']) {
            return response()->json(['message' => 'You can only add staff to your own branch.'], 403);
        }

        if ($user->role === 'branch_manager' && $data['role'] === 'branch_manager') {
            return response()->json(['message' => 'Only a School Director can create a Branch Manager.'], 403);
        }

        $staff = User::create([
            ...$data,
            // Password is auto-hashed by User::$casts['password' => 'hashed'].
            // TODO: Send a password-setup / invite email once MAIL_* credentials are configured.
            'password' => Str::random(24),
        ]);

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

        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:255'],
            'branch_id' => ['sometimes', 'exists:branches,id'],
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
        }

        $staff->update($data);

        return response()->json($staff->load('branch'));
    }

    public function destroy(Request $request, User $staff): JsonResponse
    {
        $this->authorizeStaffAccess($request, $staff);
        $staff->delete();

        return response()->json(['message' => 'Staff member removed.']);
    }
}
