<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Where the school requires two-step verification, a manager can do nothing else until it is on. */
class EnsureTwoStepIsSetUp
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->user()->mustSetUpTwoStep()) {
            return response()->json([
                'message' => 'Your school requires two-step verification. Set it up to continue.',
                'two_factor_setup_required' => true,
            ], 403);
        }

        return $next($request);
    }
}
