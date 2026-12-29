<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Branch;
use App\Models\BranchPermission;
use App\Models\RolePermission;
use App\Models\User;
use App\Services\FirebaseAccounts;
use App\Services\Invites;
use App\Services\SchoolMetrics;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class BranchController extends Controller
{
    private function authorizeBranchAccess(Request $request, Branch $branch): void
    {
        $user = $request->user();
        if ($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $branch->id) {
            abort(403, 'Forbidden for this branch.');
        }
    }

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $branches = Branch::when($user->role === 'branch_manager', fn ($q) => $q->where('id', $user->branch_id))
            ->withCount([
                'users as students_count' => fn ($q) => $q->where('role', 'student'),
                'users as teachers_count' => fn ($q) => $q->where('role', 'teacher'),
            ])
            ->get();

        return response()->json($branches);
    }

    public function store(Request $request, Invites $invites, FirebaseAccounts $firebase): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'city' => ['required', 'string', 'max:120'],
            'address' => ['required', 'string', 'max:255'],
            'student_capacity' => ['required', 'integer', 'between:1,100000'],
            'opening_date' => ['nullable', 'date'],
            'grade_levels' => ['nullable', 'array', 'max:50'],
            'grade_levels.*' => ['string', 'max:40'],
            'manager_email' => ['nullable', 'email', 'max:255'],
            'manager_name' => ['nullable', 'string', 'max:255'],
            'permission_preset' => ['nullable', 'string', 'max:120'],
        ]);
        $managerName = $data['manager_name'] ?? null;
        unset($data['manager_name']);

        [$branch, $manager] = DB::transaction(function () use ($data, $managerName, $firebase) {
            $branch = Branch::create($data);
            if (($data['permission_preset'] ?? null) === 'Limited Access') {
                $this->limitAccess($branch);
            }

            return [$branch, empty($data['manager_email']) ? null : $this->assignManager($branch, $data['manager_email'], $managerName, $firebase)];
        });
        $sent = $manager && ! $manager->email_verified_at && $invites->send($manager);

        return response()->json([
            ...$branch->toArray(),
            'manager' => $manager?->only(['id', 'name', 'email']),
            'invite_sent' => $sent,
        ], 201);
    }

    /** Creates the Branch Manager's account, or moves over a manager who has no branch. */
    private function assignManager(Branch $branch, string $email, ?string $name, FirebaseAccounts $firebase): User
    {
        $email = mb_strtolower($email);
        $user = User::where('email', $email)->first();
        if ($user && ($user->role !== 'branch_manager' || $user->branch_id)) {
            throw ValidationException::withMessages(['manager_email' => 'This email already belongs to someone else at the school. Use another email, or leave it empty.']);
        }
        if ($user) {
            $user->update(['branch_id' => $branch->id]);

            return $user;
        }

        return $firebase->addForSchool([
            'name' => $name ?: Str::headline(str_replace('.', ' ', Str::before($email, '@'))),
            'email' => $email,
            'password' => Str::random(40), // replaced through the invite email
            'role' => 'branch_manager',
            'branch_id' => $branch->id,
        ]);
    }

    /** "Limited Access": the manager can look at the branch dashboard, but change nothing. */
    private function limitAccess(Branch $branch): void
    {
        foreach (RolePermission::where('branch_manager_allowed', true)->where('branch_manager_scope', 'own_branch')
            ->where('permission_key', '!=', 'view_branch_dashboard')->pluck('permission_key') as $key) {
            BranchPermission::create(['branch_id' => $branch->id, 'permission_key' => $key, 'allowed' => false]);
        }
    }

    public function show(Request $request, Branch $branch): JsonResponse
    {
        $this->authorizeBranchAccess($request, $branch);

        return response()->json($branch->loadCount([
            'users as students_count' => fn ($q) => $q->where('role', 'student'),
            'users as teachers_count' => fn ($q) => $q->where('role', 'teacher'),
            'classes as classes_count',
        ]));
    }

    public function update(Request $request, Branch $branch): JsonResponse
    {
        $this->authorizeBranchAccess($request, $branch);
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:255'],
            'city' => ['sometimes', 'string', 'max:120'],
            'address' => ['sometimes', 'string', 'max:255'],
            'student_capacity' => ['sometimes', 'integer', 'between:1,100000'],
            'opening_date' => ['nullable', 'date'],
            'grade_levels' => ['nullable', 'array', 'max:50'],
            'grade_levels.*' => ['string', 'max:40'],
            'manager_email' => ['nullable', 'email', 'max:255'],
            'permission_preset' => ['nullable', 'string', 'max:120'],
            'status' => ['sometimes', 'in:on_track,watch,needs_attention'],
        ]);

        $branch->update($data);

        return response()->json($branch);
    }

    public function destroy(Branch $branch): JsonResponse
    {
        // Deleting the branch would also delete these, and change the school's figures.
        abort_if($branch->feeInvoices()->exists(), 422, 'This branch has invoices, so it cannot be deleted.');
        abort_if($branch->expenses()->exists(), 422, 'This branch has expenses, so it cannot be deleted.');
        $branch->delete();

        return response()->json(['message' => 'Branch deleted.']);
    }

    public function teachers(Request $request, Branch $branch, SchoolMetrics $metrics): JsonResponse
    {
        $this->authorizeBranchAccess($request, $branch);

        $teachers = $branch->users()->where('role', 'teacher')
            ->with('teachingClasses:id,teacher_id')->withOnLeave()->orderBy('name')->get();
        $classes = $metrics->forClasses($teachers->flatMap->teachingClasses->pluck('id'));

        return response()->json($teachers->map(function ($teacher) use ($classes) {
            $rates = $teacher->teachingClasses->map(fn ($c) => $classes[$c->id]['attendance_rate'])->filter(fn ($r) => $r !== null);

            return [
                ...$teacher->withoutRelations()->toArray(),
                'classes_count' => $teacher->teachingClasses->count(),
                'attendance_rate' => $rates->isNotEmpty() ? round($rates->avg(), 1) : null,
            ];
        }));
    }

    public function students(Request $request, Branch $branch, SchoolMetrics $metrics): JsonResponse
    {
        $this->authorizeBranchAccess($request, $branch);

        $students = $branch->users()->where('role', 'student')->orderBy('name')->get();
        $stats = $metrics->forStudents($students->pluck('id'));

        return response()->json($students->map(fn ($student) => [...$student->toArray(), ...$stats[$student->id]]));
    }
}
