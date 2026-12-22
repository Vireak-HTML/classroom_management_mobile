<?php

namespace App\Services;

use App\Models\BranchPermission;
use App\Models\RolePermission;
use App\Models\User;
use Illuminate\Support\Collection;

/**
 * What a Branch Manager may do: the role defaults from the Roles & Permissions screen,
 * with any overrides from the branch's own Permissions tab. Directors may do everything.
 */
class BranchPermissions
{
    /** Every permission as it applies in one branch. `scope` is own_branch, view_only or none. */
    public function effective(int $branchId): Collection
    {
        $overrides = BranchPermission::where('branch_id', $branchId)->get()->keyBy('permission_key');

        return RolePermission::orderBy('id')->get()->map(function (RolePermission $p) use ($overrides) {
            $allowed = $overrides->get($p->permission_key)?->allowed ?? $p->branch_manager_allowed;
            $default = $p->branch_manager_allowed ? $p->branch_manager_scope : 'none';

            return [
                'permission_key' => $p->permission_key,
                'label' => $p->label,
                'default_allowed' => $p->branch_manager_allowed,
                'allowed' => $allowed,
                // Turning on something that is off by default gives full access within the branch.
                'scope' => $allowed ? ($default === 'none' ? 'own_branch' : $default) : 'none',
                'is_override' => $overrides->has($p->permission_key),
            ];
        });
    }

    public function allows(User $user, string $key, bool $viewOnly = false): bool
    {
        if ($user->role !== 'branch_manager') {
            return $user->role === 'school_director';
        }
        $scope = $user->branch_id
            ? $this->effective((int) $user->branch_id)->firstWhere('permission_key', $key)['scope'] ?? 'none'
            : 'none';

        return $scope === 'own_branch' || ($viewOnly && $scope === 'view_only');
    }

    /**
     * For the portal, so it can hide what the API would refuse.
     *
     * @return array<string, string> permission key => "edit" or "view"; missing means not allowed
     */
    public function forUser(User $user): array
    {
        if ($user->role === 'school_director') {
            return RolePermission::pluck('permission_key')->mapWithKeys(fn ($key) => [$key => 'edit'])->all();
        }
        if ($user->role !== 'branch_manager' || ! $user->branch_id) {
            return [];
        }

        return $this->effective((int) $user->branch_id)
            ->where('scope', '!=', 'none')
            ->mapWithKeys(fn ($p) => [$p['permission_key'] => $p['scope'] === 'view_only' ? 'view' : 'edit'])
            ->all();
    }
}
