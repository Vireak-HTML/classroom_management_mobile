<?php

namespace App\Notifications;

use App\Models\SupportTicket;
use App\Models\User;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

/** A message from Contact Support in the app. Replying to the email reaches the person who asked. */
class SupportRequest extends Notification
{
    public function __construct(private SupportTicket $ticket, private User $from) {}

    public function via(User $user): array
    {
        return ['mail'];
    }

    public function toMail(User $user): MailMessage
    {
        $mail = (new MailMessage)
            ->subject("Help request: {$this->ticket->subject}")
            ->greeting("Hello {$user->name},")
            ->line("{$this->from->name} asked for help in ClassMaster.")
            ->line("Topic: {$this->ticket->topic}")
            ->line($this->ticket->message);

        return $this->from->hasPlaceholderEmail()
            ? $mail->line("This student has no email address. Student number: {$this->from->student_code}")
            : $mail->replyTo($this->from->email, $this->from->name)->line("Reply to this email to answer {$this->from->name}.");
    }
}
