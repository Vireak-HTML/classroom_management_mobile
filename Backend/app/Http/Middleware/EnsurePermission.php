<?php

namespace App\Http\Middleware;

use App\Services\BranchPermissions;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Applies the Roles & Permissions switches to Branch Managers, e.g. `permission:send_announcements`,
 * or `permission:view_finance,view` when read-only access is enough. Other roles pass through:
 * the `role` middleware and the controllers decide what they may do.
 */
class EnsurePermission
{
    public function __construct(private BranchPermissions $permissions) {}

    public function handle(Request $request, Closure $next, string $key, ?string $mode = null): Response
    {
        $user = $request->user();
        if ($user->role === 'branch_manager' && ! $this->permissions->allows($user, $key, $mode === 'view')) {
            return response()->json(['message' => 'The School Director has not given your branch this permission.'], 403);
        }

        return $next($request);
    }
}
