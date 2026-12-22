<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Contracts\Encryption\DecryptException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Str;

/**
 * Two-step verification: a code from an authenticator app (RFC 6238 with the settings every app
 * uses: SHA-1, 6 digits, 30 seconds), or a backup code that works once.
 */
class TwoStep
{
    private const SECONDS = 30;

    private const BASE32 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

    /** Without the letters and digits that are easily mixed up on paper. */
    private const BACKUP_ALPHABET = 'abcdefghjkmnpqrstuvwxyz23456789';

    /** Wrong codes per account before it has to wait. */
    private const TRIES = 5;

    private const WAIT_SECONDS = 900;

    /** Makes a new key. It only counts after confirm(), so a half-finished setup locks nobody out. */
    public function start(User $user): array
    {
        $this->turnOff($user);
        $secret = implode('', array_map(fn () => self::BASE32[random_int(0, 31)], range(1, 32)));
        $user->forceFill(['two_factor_secret' => $secret])->save();

        return [
            'secret' => $secret,
            'url' => 'otpauth://totp/ClassMaster:'.rawurlencode($user->email).'?'.http_build_query(['secret' => $secret, 'issuer' => 'ClassMaster']),
        ];
    }

    /** Turns it on when the app shows the right code. Returns the backup codes, or null for a wrong code. */
    public function confirm(User $user, string $code): ?array
    {
        if (! $this->check($user, $code)) {
            return null;
        }
        $user->forceFill(['two_factor_enabled' => true, 'two_factor_confirmed_at' => now()])->save();

        return $this->newBackupCodes($user);
    }

    /** Replaces the backup codes. Only hashes are stored, so this is the one time they can be shown. */
    public function newBackupCodes(User $user): array
    {
        $codes = array_map(fn () => implode('', array_map(
            fn () => self::BACKUP_ALPHABET[random_int(0, strlen(self::BACKUP_ALPHABET) - 1)], range(1, 10)
        )), range(1, 8));
        $user->forceFill(['two_factor_recovery_codes' => array_map($this->hash(...), $codes)])->save();

        return array_map(fn (string $code) => substr($code, 0, 5).'-'.substr($code, 5), $codes);
    }

    /** Skips the model, which would first try to read a key that may belong to another APP_KEY. */
    public function turnOff(User $user): void
    {
        User::whereKey($user->id)->update([
            'two_factor_enabled' => false,
            'two_factor_secret' => null,
            'two_factor_recovery_codes' => null,
            'two_factor_confirmed_at' => null,
        ]);
        $user->refresh();
    }

    public function check(User $user, string $code): bool
    {
        $tries = "two-step-tries:{$user->id}";
        abort_if(RateLimiter::tooManyAttempts($tries, self::TRIES), 429, 'Too many wrong codes. Wait 15 minutes and try again.');
        RateLimiter::hit($tries, self::WAIT_SECONDS);

        $code = mb_strtolower(preg_replace('/[\s-]+/', '', $code));
        $valid = preg_match('/^\d{6}$/', $code) ? $this->isCurrentCode($user, $code) : $this->useBackupCode($user, $code);
        if ($valid) {
            RateLimiter::clear($tries);
        }

        return $valid;
    }

    /** Remembers for ten minutes that this person's password was right. */
    public function challenge(User $user): string
    {
        $challenge = Str::random(40);
        Cache::put("two-step-challenge:$challenge", $user->id, now()->addMinutes(10));

        return $challenge;
    }

    public function challenged(string $challenge): ?User
    {
        return User::find(Cache::get("two-step-challenge:$challenge"));
    }

    public function endChallenge(string $challenge): void
    {
        Cache::forget("two-step-challenge:$challenge");
    }

    public static function codeAt(string $secret, int $step): string
    {
        $bits = '';
        foreach (str_split($secret) as $letter) {
            $bits .= str_pad(decbin(strpos(self::BASE32, $letter)), 5, '0', STR_PAD_LEFT);
        }
        $key = implode('', array_map(fn ($byte) => chr(bindec($byte)), str_split(substr($bits, 0, intdiv(strlen($bits), 8) * 8), 8)));

        $hash = hash_hmac('sha1', pack('J', $step), $key, true);
        $number = unpack('N', $hash, ord($hash[19]) & 0xF)[1] & 0x7FFFFFFF;

        return str_pad((string) ($number % 1_000_000), 6, '0', STR_PAD_LEFT);
    }

    /** Also accepts the code before and after, because phone clocks differ. Each code works once. */
    private function isCurrentCode(User $user, string $code): bool
    {
        try {
            $secret = $user->two_factor_secret;
        } catch (DecryptException) {
            abort(503, 'The server can’t read your two-step verification key, because its APP_KEY has changed. Ask for a reset.');
        }
        if (! $secret) {
            return false;
        }

        $now = intdiv(now()->timestamp, self::SECONDS);
        foreach ([$now, $now - 1, $now + 1] as $step) {
            if (hash_equals(self::codeAt($secret, $step), $code)) {
                return Cache::add("two-step-used:{$user->id}:$step", true, 4 * self::SECONDS);
            }
        }

        return false;
    }

    private function useBackupCode(User $user, string $code): bool
    {
        return DB::transaction(function () use ($user, $code) {
            $codes = User::lockForUpdate()->find($user->id)->two_factor_recovery_codes ?? [];
            $left = array_values(array_diff($codes, [$this->hash($code)]));
            if (count($left) === count($codes)) {
                return false;
            }
            $user->forceFill(['two_factor_recovery_codes' => $left])->save();

            return true;
        });
    }

    private function hash(string $code): string
    {
        return hash_hmac('sha256', $code, config('app.key'));
    }
}
