<?php

use App\Http\Middleware\EnsurePermission;
use App\Http\Middleware\EnsureRole;
use App\Http\Middleware\EnsureTwoStepIsSetUp;
use App\Http\Middleware\NormalizeEmail;
use App\Http\Middleware\SecurityHeaders;
use App\Services\OneDevice;
use Carbon\CarbonInterface;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware) {
        $middleware->trustProxies(at: '*');
        $middleware->redirectGuestsTo(fn () => null); // there is no sign-in page here to send anyone to
        $middleware->alias([
            'role' => EnsureRole::class,
            'permission' => EnsurePermission::class,
            'two-step' => EnsureTwoStepIsSetUp::class,
        ]);
        $middleware->append(SecurityHeaders::class);
        $middleware->api(append: [NormalizeEmail::class]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson()
        );
        $exceptions->render(fn (AuthenticationException $e, Request $request) => OneDevice::replaced($request->bearerToken())
            ? response()->json(['message' => OneDevice::SIGNED_OUT, 'signed_in_elsewhere' => true], 401)
            : null);
        $exceptions->render(fn (ThrottleRequestsException $e) => response()->json([
            'message' => 'Too many tries. Try again in '.now()->addSeconds((int) ($e->getHeaders()['Retry-After'] ?? 60))->diffForHumans(['syntax' => CarbonInterface::DIFF_ABSOLUTE]).'.',
        ], 429, $e->getHeaders()));
    })->create();
