<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\RateLimiter;

/** Asks signed-in people for their password again, so that an unlocked phone or computer isn't enough. */
class PasswordCheck
{
    private const TRIES = 10;

    private const WAIT_SECONDS = 900;

    public function __construct(private FirebaseAccounts $firebase) {}

    public function matches(User $user, string $password): bool
    {
        $tries = "password-tries:{$user->id}";
        abort_if(RateLimiter::tooManyAttempts($tries, self::TRIES), 429, 'Too many wrong passwords. Wait 15 minutes and try again.');
        RateLimiter::hit($tries, self::WAIT_SECONDS);

        if (! $this->firebase->passwordMatches($user, $password)) {
            return false;
        }
        RateLimiter::clear($tries);

        return true;
    }
}
