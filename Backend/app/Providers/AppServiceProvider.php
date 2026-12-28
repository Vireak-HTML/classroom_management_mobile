<?php

namespace App\Providers;

use App\Models\User;
use App\Notifications\PasswordLink;
use App\Services\BrowserPush;
use App\Services\FirebaseAccounts;
use App\Support\PortalSession;
use Closure;
use GuzzleHttp\Client;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;
use Kreait\Firebase\Factory;
use Laravel\Sanctum\PersonalAccessToken;
use Laravel\Sanctum\Sanctum;
use Psr\Http\Client\ClientInterface;
use Symfony\Component\Mailer\Bridge\Brevo\Transport\BrevoTransportFactory;
use Symfony\Component\Mailer\Transport\Dsn;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        // A push service answers right away, and has no reason to send us anywhere else.
        $this->app->when(BrowserPush::class)->needs(ClientInterface::class)
            ->give(fn () => new Client(['timeout' => 10, 'allow_redirects' => false, 'http_errors' => false]));

        $this->app->bind(FirebaseAccounts::CLIENT, fn () => (new Factory)->withServiceAccount(config('firebase.projects.app.credentials'))
            ->createApiClient(['base_uri' => 'https://identitytoolkit.googleapis.com/v1/', 'timeout' => 15]));
    }

    public function boot(): void
    {
        // The API has no reset page of its own; the emailed link opens the web portal.
        ResetPassword::createUrlUsing(fn (User $user, string $token) => PasswordLink::for($user, $token));

        Mail::extend('brevo', fn () => (new BrevoTransportFactory)->create(
            new Dsn('brevo+api', 'default', config('services.brevo.key'))
        ));

        $this->limitRequests();

        // Without this, PostgreSQL answers an id like "abc" with an error.
        foreach (['academicYear', 'announcement', 'approval', 'assignment', 'branch', 'calendarEvent', 'conversation', 'expense', 'helpArticle', 'invoice', 'material',
            'notification', 'payment', 'report', 'schedule', 'schoolClass', 'staff', 'student', 'studyGroup', 'submission', 'term'] as $id) {
            Route::pattern($id, '[0-9]{1,18}');
        }

        Sanctum::authenticateAccessTokensUsing(
            fn (PersonalAccessToken $token, bool $isValid) => $isValid && ! PortalSession::idleTooLong($token)
        );
    }

    /** Far above what the apps need, and far below what it takes to guess a password or flood the school. */
    private function limitRequests(): void
    {
        // A whole classroom can share one internet address, so the strict limits are per account.
        RateLimiter::for('auth', function (Request $request) {
            $account = is_string($request->input('email')) ? mb_strtolower($request->input('email')) : '';

            return [
                Limit::perMinute(10)->by("account:$account"),
                Limit::perHour(40)->by("account-hour:$account"),
                Limit::perMinute(120)->by('address:'.$this->address($request)),
            ];
        });
        RateLimiter::for('sign-up', fn (Request $request) => Limit::perHour(200)->by($this->address($request)));
        RateLimiter::for('firebase', fn (Request $request) => Limit::perMinute(120)->by($this->address($request))); // nobody can guess a token
        RateLimiter::for('two-step', fn (Request $request) => Limit::perMinute(30)->by($this->address($request)));

        $perPerson = fn (string $name, Closure $limits) => RateLimiter::for($name, fn (Request $request) => $limits($request->user()->id));
        $perPerson('api', fn (int $id) => Limit::perMinute(300)->by($id));
        $perPerson('messages', fn (int $id) => Limit::perMinute(30)->by($id));
        $perPerson('support', fn (int $id) => Limit::perHour(5)->by($id));
        $perPerson('reports', fn (int $id) => Limit::perMinute(20)->by($id));
        $perPerson('uploads', fn (int $id) => [Limit::perMinute(20)->by("minute:$id"), Limit::perDay(150)->by("day:$id")]);
        $perPerson('class-invites', fn (int $id) => [Limit::perMinute(5)->by("minute:$id"), Limit::perDay(30)->by("day:$id")]);
    }

    private function address(Request $request): string
    {
        return (config('services.behind_cloudflare') ? $request->header('CF-Connecting-IP') : null) ?? (string) $request->ip();
    }
}
