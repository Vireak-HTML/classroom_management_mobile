<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\RolePermission;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RolePermissionController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json(RolePermission::orderBy('id')->get());
    }

    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'permissions' => ['required', 'array'],
            'permissions.*.permission_key' => ['required', 'exists:role_permissions,permission_key'],
            'permissions.*.branch_manager_allowed' => ['required', 'boolean'],
            'permissions.*.branch_manager_scope' => ['required', 'in:own_branch,view_only,none'],
        ]);

        foreach ($data['permissions'] as $item) {
            RolePermission::where('permission_key', $item['permission_key'])->update([
                'branch_manager_allowed' => $item['branch_manager_allowed'],
                'branch_manager_scope' => $item['branch_manager_scope'],
            ]);
        }

        return response()->json(RolePermission::orderBy('id')->get());
    }
}
