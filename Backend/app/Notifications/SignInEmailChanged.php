<?php

namespace App\Notifications;

use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

/** Goes to the old address, so the owner finds out when it wasn't them. */
class SignInEmailChanged extends Notification
{
    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    public function toMail(object $notifiable): MailMessage
    {
        return (new MailMessage)->subject('Your ClassMaster email was changed')
            ->line('This address no longer signs in to your ClassMaster account, because the email of the account was changed.')
            ->line('If that wasn’t you, tell your school right away.');
    }
}
