<?php

namespace App\Notifications;

use App\Models\User;

class PasswordLink
{
    /**
     * The portal page where a password is chosen. Everything after "#" stays in the browser,
     * so the token never reaches a web server's logs.
     */
    public static function for(User $user, string $token, bool $invite = false): string
    {
        return config('app.frontend_url').'/#/reset-password?'.http_build_query([
            'token' => $token,
            'email' => $user->email,
            ...($invite ? ['invite' => 1] : []),
        ]);
    }
}
