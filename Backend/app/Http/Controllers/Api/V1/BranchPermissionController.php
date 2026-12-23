<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Branch;
use App\Models\BranchPermission;
use App\Services\BranchPermissions;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/** Branch › Permissions tab: per-branch overrides of the Branch Manager role defaults. */
class BranchPermissionController extends Controller
{
    public function __construct(private BranchPermissions $permissions) {}

    public function index(Request $request, Branch $branch): JsonResponse
    {
        $this->authorizeBranch($request, $branch);

        return response()->json($this->permissions->effective($branch->id));
    }

    public function update(Request $request, Branch $branch): JsonResponse
    {
        $this->authorizeBranch($request, $branch);
        $data = $request->validate([
            'permissions' => ['required', 'array', 'min:1'],
            'permissions.*.permission_key' => ['required', 'distinct', 'exists:role_permissions,permission_key'],
            'permissions.*.allowed' => ['required', 'boolean'],
        ]);

        DB::transaction(function () use ($data, $branch) {
            foreach ($data['permissions'] as $item) {
                BranchPermission::updateOrCreate(
                    ['branch_id' => $branch->id, 'permission_key' => $item['permission_key']],
                    ['allowed' => $item['allowed']],
                );
            }
        });

        return response()->json($this->permissions->effective($branch->id));
    }

    /** "Reset to default" */
    public function reset(Request $request, Branch $branch): JsonResponse
    {
        $this->authorizeBranch($request, $branch);
        BranchPermission::where('branch_id', $branch->id)->delete();

        return response()->json($this->permissions->effective($branch->id));
    }

    private function authorizeBranch(Request $request, Branch $branch): void
    {
        $user = $request->user();
        abort_if($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $branch->id, 403, 'Forbidden for this branch.');
    }
}
