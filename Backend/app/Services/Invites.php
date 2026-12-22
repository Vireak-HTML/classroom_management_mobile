<?php

namespace App\Services;

use App\Models\User;
use App\Notifications\AccountInvite;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Password;

class Invites
{
    public function __construct(private Notifier $notifier) {}

    /**
     * Emails a link for choosing a password. A student without an email of their own is
     * invited through their guardian. Returns false when nothing could be sent.
     */
    public function send(User $user): bool
    {
        if (! $user->routeNotificationForMail()) {
            return false;
        }

        $sent = $this->notifier->email($user, new AccountInvite(Password::broker('invites')->createToken($user)));
        if ($sent) {
            $user->forceFill(['invited_at' => now()])->save();
        }

        return $sent;
    }

    /** The "Send invite again" buttons. */
    public function respond(User $user): JsonResponse
    {
        if ($user->email_verified_at) {
            return response()->json(['message' => 'This person has already chosen a password.'], 422);
        }
        if (! $user->routeNotificationForMail()) {
            return response()->json(['message' => 'Add an email address or a guardian email first.'], 422);
        }
        if ($user->invited_at?->gt(now()->subMinute())) {
            return response()->json(['message' => 'An invite was just sent. Wait a minute before sending another.'], 429);
        }

        return $this->send($user)
            ? response()->json(['message' => 'Invite sent.', 'invited_at' => $user->invited_at])
            : response()->json(['message' => 'The email could not be sent. Try again later.'], 502);
    }
}
