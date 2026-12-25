<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;

abstract class Controller
{
    /** The branch to show: a Branch Manager's own, or the one a Director filters by. Null means all. */
    protected function branchFilter(Request $request): ?int
    {
        $data = $request->validate(['branch_id' => ['nullable', 'integer']]);
        $user = $request->user();

        return $user->role === 'branch_manager' ? (int) $user->branch_id : ($data['branch_id'] ?? null);
    }
}
