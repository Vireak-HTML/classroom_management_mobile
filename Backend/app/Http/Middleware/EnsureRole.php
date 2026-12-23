<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();
        if (! $user || ! in_array($user->role, $roles, true)) {
            return response()->json(['message' => 'Forbidden for your role.'], 403);
        }

        // Controllers skip branch filtering when there is no branch, so an unassigned
        // manager (e.g. after their branch is deleted) must not get through.
        if ($user->role === 'branch_manager' && ! $user->branch_id) {
            return response()->json(['message' => 'Your account is not assigned to a branch.'], 403);
        }

        return $next($request);
    }
}
