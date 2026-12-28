<?php

namespace App\Support;

use App\Models\SchoolSetting;
use Laravel\Sanctum\PersonalAccessToken;

/** "Sign out automatically" on the Security settings page. It covers the portal, not the mobile app. */
class PortalSession
{
    public static function idleTooLong(PersonalAccessToken $token): bool
    {
        if (! $token->tokenable?->usesPortal()) {
            return false;
        }
        $minutes = SchoolSetting::autoSignOutMinutes();

        return $minutes > 0 && ($token->last_used_at ?? $token->created_at)->lt(now()->subMinutes($minutes));
    }
}
