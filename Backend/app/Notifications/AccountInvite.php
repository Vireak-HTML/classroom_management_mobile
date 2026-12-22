<?php

namespace App\Notifications;

use App\Models\User;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

/** Sent when the school creates an account: the link lets them choose a password. */
class AccountInvite extends Notification
{
    public function __construct(private string $token) {}

    public function via(User $user): array
    {
        return ['mail'];
    }

    public function toMail(User $user): MailMessage
    {
        $school = config('app.name');
        $mail = (new MailMessage)
            ->subject("Your {$school} account is ready")
            ->greeting("Hello {$user->name},")
            ->line('Your school has created an account for you. Choose a password to start using it.')
            ->action('Choose a password', PasswordLink::for($user, $this->token, invite: true))
            ->line("Sign in with: {$user->signInName()}")
            ->line('This link works for 7 days. After that, ask your school to send a new invite.');

        return in_array($user->role, ['school_director', 'branch_manager'], true)
            ? $mail
            : $mail->line('After choosing a password, sign in with the ClassMaster mobile app.');
    }
}
