<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

// Public health check for Render (resolves to: /api/health)
Route::get('/health', function () {
    return response()->json([
        'status' => 'ok',
        'timestamp' => now()->toIso8601String(),
    ]);
});

// Versioned API routes (resolves to: /api/v1/...)
Route::prefix('v1')->group(function () {

    // Public auth routes (e.g., /api/v1/login)
    // Route::post('/login', [AuthController::class, 'login']);

    // Protected routes requiring Sanctum token
    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/user', function (Request $request) {
            return $request->user();
        });

        // Add your ClassMaster routes here (classes, attendance, grades, etc.)
    });
});
