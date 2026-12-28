<?php

namespace App\Services;

use App\Models\AppNotification;
use App\Models\User;
use Illuminate\Notifications\Notification;
use Illuminate\Support\Facades\Notification as Mail;
use Throwable;

/** Notifications in the apps and on people's devices, and emails. Respects each person's notification settings. */
class Notifier
{
    /** Notification type => the setting that turns it off. Types not listed are always sent. */
    private const SETTINGS = [
        'assignment_reminder' => 'assignment_due_reminders',
        'attendance' => 'attendance_alerts',
        'low_attendance' => 'low_attendance_alert',
        'overdue_fees' => 'overdue_fees_alert',
        'daily_summary' => 'daily_summary',
    ];

    /** Settings that stay off until the person turns them on. */
    private const OFF_BY_DEFAULT = ['overdue_fees_alert'];

    public function __construct(private Push $push) {}

    /**
     * @param  iterable<int>  $userIds
     * @return int how many people were notified
     */
    public function send(iterable $userIds, string $type, string $title, ?string $body = null, array $data = []): int
    {
        $users = User::whereIn('id', collect($userIds)->unique()->all())->get(['id', 'notification_preferences'])
            ->filter(fn (User $user) => ! isset(self::SETTINGS[$type]) || $this->wants($user, self::SETTINGS[$type]));

        $now = now();
        foreach ($users->chunk(500) as $chunk) {
            AppNotification::insert($chunk->map(fn (User $user) => [
                'user_id' => $user->id,
                'type' => $type,
                'title' => $title,
                'body' => $body,
                'data' => json_encode((object) $data),
                'created_at' => $now,
                'updated_at' => $now,
            ])->values()->all());
        }

        $this->push->send($users->pluck('id'), $title, $body, ['type' => $type, ...array_filter($data, is_scalar(...))]);

        return $users->count();
    }

    public function wants(User $user, string $setting): bool
    {
        return (bool) ($user->notification_preferences[$setting] ?? ! in_array($setting, self::OFF_BY_DEFAULT, true));
    }

    /** Sends an email now. A mail problem is logged and must never undo the action that caused it. */
    public function email(mixed $to, Notification $mail): bool
    {
        try {
            Mail::sendNow($to, $mail);

            return true;
        } catch (Throwable $e) {
            report($e);

            return false;
        }
    }
}
