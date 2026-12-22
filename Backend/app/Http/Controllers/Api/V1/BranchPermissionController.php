<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Branch;
use App\Models\BranchPermission;
use App\Models\RolePermission;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/** Branch › Permissions tab: per-branch overrides of the Branch Manager role defaults. */
class BranchPermissionController extends Controller
{
    public function index(Request $request, Branch $branch): JsonResponse
    {
        $user = $request->user();
        abort_if($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $branch->id, 403, 'Forbidden for this branch.');

        return response()->json($this->effective($branch));
    }

    public function update(Request $request, Branch $branch): JsonResponse
    {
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

        return response()->json($this->effective($branch));
    }

    /** "Reset to default" */
    public function reset(Branch $branch): JsonResponse
    {
        BranchPermission::where('branch_id', $branch->id)->delete();

        return response()->json($this->effective($branch));
    }

    private function effective(Branch $branch): Collection
    {
        $overrides = BranchPermission::where('branch_id', $branch->id)->get()->keyBy('permission_key');

        return RolePermission::orderBy('id')->get()->map(fn (RolePermission $p) => [
            'permission_key' => $p->permission_key,
            'label' => $p->label,
            'default_allowed' => $p->branch_manager_allowed,
            'allowed' => $overrides->get($p->permission_key)?->allowed ?? $p->branch_manager_allowed,
            'is_override' => $overrides->has($p->permission_key),
        ]);
    }
}
