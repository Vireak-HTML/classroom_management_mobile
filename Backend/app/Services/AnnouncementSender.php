<?php

namespace App\Services;

use App\Models\Announcement;
use App\Models\AnnouncementRecipient;
use App\Models\User;
use Illuminate\Support\Str;

class AnnouncementSender
{
    public function __construct(private Notifier $notifier) {}

    /** Notifies the audience, skipping anyone who already read it. Returns how many were notified. */
    public function deliver(Announcement $announcement): int
    {
        $roles = match ($announcement->audience) {
            'teachers' => ['teacher'],
            'students' => ['student'],
            'parents' => [], // guardians have no accounts yet
            default => ['branch_manager', 'staff', 'teacher', 'student'],
        };
        $classId = $announcement->school_class_id;

        $userIds = User::whereIn('role', $roles)
            ->when($announcement->branch_id, fn ($q, $branchId) => $q->where('branch_id', $branchId))
            ->when($classId, fn ($q) => $q->where(fn ($c) => $c
                ->whereHas('enrolledClasses', fn ($e) => $e->where('school_classes.id', $classId))
                ->orWhereHas('teachingClasses', fn ($t) => $t->where('id', $classId))))
            ->whereNotIn('id', $announcement->recipients()->whereNotNull('read_at')->select('user_id'))
            ->pluck('id');

        foreach ($userIds->chunk(500) as $chunk) {
            AnnouncementRecipient::upsert(
                $chunk->map(fn ($id) => ['announcement_id' => $announcement->id, 'user_id' => $id, 'delivered_at' => now()])->values()->all(),
                ['announcement_id', 'user_id'], ['delivered_at'],
            );
        }

        return $this->notifier->send($userIds, 'announcement', $announcement->title,
            Str::limit($announcement->message, 200), ['announcement_id' => $announcement->id]);
    }
}
