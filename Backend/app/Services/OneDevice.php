<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * An account works on one device at a time. The newest sign-in wins, so someone who lost a phone
 * can always get back in.
 */
class OneDevice
{
    public const SIGNED_OUT = 'You were signed out because your account was used to sign in on another device. If that wasn’t you, sign in and change your password.';

    /**
     * Returns the new access token and ends the sessions on other devices. The portal sends the same
     * $deviceId from every tab of a browser; without one, every earlier session counts as another device.
     */
    public function signIn(User $user, string $deviceName, ?string $deviceId = null): string
    {
        return DB::transaction(function () use ($user, $deviceName, $deviceId) {
            // Without this, two sign-ins at the same moment would both stay.
            User::whereKey($user->id)->lockForUpdate()->first();

            $others = $user->tokens()
                ->when($deviceId, fn ($q) => $q->where(fn ($q) => $q->whereNull('device_id')->orWhere('device_id', '!=', $deviceId)))
                ->get();
            foreach ($others as $token) {
                Cache::put(self::key($token->token), true, now()->addWeek());
                $token->delete();
            }

            $new = $user->createToken($deviceName);
            $new->accessToken->forceFill(['device_id' => $deviceId])->save();

            return $new->plainTextToken;
        });
    }

    /** Whether this access token ended because of a sign-in elsewhere, so the old device can say why. */
    public static function replaced(?string $accessToken): bool
    {
        return $accessToken !== null && Cache::has(self::key(hash('sha256', Str::afterLast($accessToken, '|'))));
    }

    private static function key(string $tokenHash): string
    {
        return "signed-in-elsewhere:$tokenHash";
    }
}
