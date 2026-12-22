<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Announcement;
use App\Models\AnnouncementRecipient;
use App\Models\AppNotification;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class AnnouncementController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = Announcement::query();

        if ($user->role !== 'school_director') {
            $query->where(function ($q) use ($user) {
                $q->whereNull('branch_id');
                if ($user->branch_id) {
                    $q->orWhere('branch_id', $user->branch_id);
                }
            });

            if ($user->role === 'teacher') {
                $query->whereIn('audience', ['all_branches', 'teachers'])
                    ->where('status', 'sent');
            } elseif ($user->role === 'student') {
                $enrolledClassIds = $user->enrolledClasses()->pluck('school_classes.id')->all();
                $query->whereIn('audience', ['all_branches', 'students'])
                    ->where('status', 'sent')
                    ->where(function ($q) use ($enrolledClassIds) {
                        $q->whereNull('school_class_id');
                        if (! empty($enrolledClassIds)) {
                            $q->orWhereIn('school_class_id', $enrolledClassIds);
                        }
                    });
            }
        }

        return response()->json($query
            ->withExists(['recipients as is_read' => fn ($q) => $q->where('user_id', $user->id)->whereNotNull('read_at')])
            ->latest()->get());
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'branch_id' => ['nullable', 'exists:branches,id'],
            'school_class_id' => ['nullable', 'exists:school_classes,id'],
            'audience' => ['required', Rule::in(['all_branches', 'teachers', 'students', 'parents'])],
            'title' => ['required', 'string', 'max:255'],
            'message' => ['required', 'string'],
            'scheduled_at' => ['nullable', 'date', 'after:now'],
        ]);

        if ($user->role === 'branch_manager') {
            $data['branch_id'] = $user->branch_id;
        }

        $isScheduled = ! empty($data['scheduled_at']);
        $announcement = Announcement::create([
            ...$data,
            'created_by' => $user->id,
            'status' => $isScheduled ? 'scheduled' : 'sent',
            'sent_at' => $isScheduled ? null : now(),
        ]);

        if (! $isScheduled) {
            $this->deliver($announcement);
        }

        return response()->json($announcement, 201);
    }

    public function show(Request $request, Announcement $announcement): JsonResponse
    {
        $this->authorizeView($request, $announcement);

        if (in_array($request->user()->role, ['school_director', 'branch_manager'], true)) {
            $delivered = $announcement->recipients()->count();
            $read = $announcement->recipients()->whereNotNull('read_at')->count();
            $announcement->setAttribute('delivery', ['delivered' => $delivered, 'read' => $read, 'not_read' => $delivered - $read]);
        }

        return response()->json($announcement);
    }

    public function markRead(Request $request, Announcement $announcement): JsonResponse
    {
        $this->authorizeView($request, $announcement);
        $recipient = AnnouncementRecipient::firstOrCreate(
            ['announcement_id' => $announcement->id, 'user_id' => $request->user()->id],
            ['delivered_at' => now()],
        );
        if (! $recipient->read_at) {
            $recipient->update(['read_at' => now()]);
        }

        return response()->json(['read_at' => $recipient->read_at]);
    }

    /** "Send again": reminds everyone who has not read it, including people who joined since. */
    public function resend(Request $request, Announcement $announcement): JsonResponse
    {
        $this->authorizeManage($request, $announcement);
        $announcement->update(['status' => 'sent', 'sent_at' => now()]);

        return response()->json(['message' => 'Announcement sent again.', 'sent_to' => $this->deliver($announcement)]);
    }

    public function destroy(Request $request, Announcement $announcement): JsonResponse
    {
        $this->authorizeManage($request, $announcement);
        $announcement->delete();

        return response()->json(['message' => 'Announcement deleted.']);
    }

    private function authorizeManage(Request $request, Announcement $announcement): void
    {
        $user = $request->user();
        if ($user->role === 'branch_manager' && (int) $announcement->branch_id !== (int) $user->branch_id) {
            abort(403, 'Forbidden for this announcement.');
        }
    }

    /** Notifies the audience, skipping anyone who already read it. Returns how many were notified. */
    private function deliver(Announcement $announcement): int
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

        $now = now();
        foreach ($userIds->chunk(500) as $chunk) {
            AnnouncementRecipient::upsert(
                $chunk->map(fn ($id) => ['announcement_id' => $announcement->id, 'user_id' => $id, 'delivered_at' => $now])->values()->all(),
                ['announcement_id', 'user_id'], ['delivered_at'],
            );
            AppNotification::insert($chunk->map(fn ($id) => [
                'user_id' => $id,
                'type' => 'announcement',
                'title' => $announcement->title,
                'body' => Str::limit($announcement->message, 200),
                'data' => json_encode(['announcement_id' => $announcement->id]),
                'created_at' => $now,
                'updated_at' => $now,
            ])->values()->all());
        }

        return $userIds->count();
    }

    private function authorizeView(Request $request, Announcement $announcement): void
    {
        $user = $request->user();

        if ($user->role !== 'school_director') {
            if ($announcement->branch_id && (int) $announcement->branch_id !== (int) $user->branch_id) {
                abort(403, 'Forbidden for this announcement.');
            }
            if ($user->role === 'teacher' && (! in_array($announcement->audience, ['all_branches', 'teachers'], true) || $announcement->status !== 'sent')) {
                abort(403, 'Forbidden for this announcement.');
            }
            if ($user->role === 'student' && (! in_array($announcement->audience, ['all_branches', 'students'], true) || $announcement->status !== 'sent')) {
                abort(403, 'Forbidden for this announcement.');
            }
        }
    }
}
