<?php

namespace App\Providers;

use App\Models\SchoolSetting;
use App\Models\User;
use App\Notifications\PasswordLink;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use Laravel\Sanctum\PersonalAccessToken;
use Laravel\Sanctum\Sanctum;
use Symfony\Component\Mailer\Bridge\Brevo\Transport\BrevoTransportFactory;
use Symfony\Component\Mailer\Transport\Dsn;

class AppServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        // The API has no reset page of its own; the emailed link opens the web portal.
        ResetPassword::createUrlUsing(fn (User $user, string $token) => PasswordLink::for($user, $token));

        Mail::extend('brevo', fn () => (new BrevoTransportFactory)->create(
            new Dsn('brevo+api', 'default', config('services.brevo.key'))
        ));

        // A whole classroom can share one internet address, so the strict limit is per account.
        RateLimiter::for('auth', fn (Request $request) => [
            Limit::perMinute(10)->by('account:'.mb_strtolower((string) $request->input('email'))),
            Limit::perMinute(120)->by('address:'.$request->ip()),
        ]);

        Sanctum::authenticateAccessTokensUsing(
            fn (PersonalAccessToken $token, bool $isValid) => $isValid && ! $this->idleTooLong($token)
        );
    }

    /** "Sign out automatically" on the Security settings page. It covers the portal, not the mobile app. */
    private function idleTooLong(PersonalAccessToken $token): bool
    {
        if (! in_array($token->tokenable?->role, ['school_director', 'branch_manager'], true)) {
            return false;
        }
        $minutes = SchoolSetting::autoSignOutMinutes();

        return $minutes > 0 && ($token->last_used_at ?? $token->created_at)->lt(now()->subMinutes($minutes));
    }
}
