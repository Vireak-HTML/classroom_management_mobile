<?php

namespace App\Notifications;

use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

/** A plain email to someone who uses the portal, with a button that opens the right page. */
class PortalEmail extends Notification
{
    /**
     * @param  array<int, string>  $lines
     * @param  array{name: string, content: string}|null  $csv
     */
    public function __construct(
        private string $subject,
        private array $lines,
        private string $button = 'Open ClassMaster',
        private string $page = '/director/dashboard',
        private ?array $csv = null,
    ) {}

    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    public function toMail(object $notifiable): MailMessage
    {
        $mail = (new MailMessage)->subject($this->subject)->lines($this->lines)
            ->action($this->button, config('app.frontend_url').'/#'.$this->page);

        return $this->csv
            ? $mail->attachData($this->csv['content'], $this->csv['name'], ['mime' => 'text/csv'])
            : $mail;
    }
}
