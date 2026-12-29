<?php

namespace App\Services;

use App\Models\User;
use App\Notifications\AccountInvite;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Password;
use Throwable;

class Invites
{
    public function __construct(private Notifier $notifier, private FirebaseAccounts $firebase) {}

    /**
     * Someone Firebase knows gets its link to confirm their address, and others a link for choosing a password.
     * A student without an email of their own is invited through their guardian. Returns false when nothing was sent.
     */
    public function send(User $user): bool
    {
        if (! $user->routeNotificationForMail()) {
            return false;
        }

        $sent = $user->firebase_uid
            ? $this->sendConfirmation($user)
            : $this->notifier->email($user, new AccountInvite(Password::broker('invites')->createToken($user)));
        if ($sent) {
            $user->forceFill(['invited_at' => now()])->save();
        }

        return $sent;
    }

    /** After the school added someone, or their address. It must never undo that, so a problem is only logged. */
    public function welcome(User $user): void
    {
        // The Staff role can't sign in anywhere yet. Without Firebase, the school only hands over the password.
        if ($user->firebase_uid && $user->role !== 'staff') {
            $this->send($user);
        }
    }

    private function sendConfirmation(User $user): bool
    {
        try {
            if ($this->firebase->isConfirmed($user)) {
                return false;
            }
            $this->firebase->emailConfirmation($user);

            return true;
        } catch (Throwable $e) {
            report($e);

            return false;
        }
    }

    /** The "Send invite again" buttons. */
    public function respond(User $user): JsonResponse
    {
        if ($user->email_verified_at) {
            return response()->json(['message' => 'This person already uses their account.'], 422);
        }
        if (! $user->routeNotificationForMail()) {
            return response()->json(['message' => 'Add an email address or a guardian email first.'], 422);
        }
        if ($user->invited_at?->gt(now()->subMinute())) {
            return response()->json(['message' => 'An invite was just sent. Wait a minute before sending another.'], 429);
        }

        return $this->send($user)
            ? response()->json(['message' => 'Invite sent.', 'invited_at' => $user->invited_at])
            : response()->json(['message' => 'The email was not sent. If they confirmed their address before, they can sign in now. Otherwise try again later.'], 502);
    }
}
