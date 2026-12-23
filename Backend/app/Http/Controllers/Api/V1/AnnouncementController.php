<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Announcement;
use App\Models\AnnouncementRecipient;
use App\Services\AnnouncementSender;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AnnouncementController extends Controller
{
    public function __construct(private AnnouncementSender $sender) {}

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
            $this->sender->deliver($announcement);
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

        return response()->json(['message' => 'Announcement sent again.', 'sent_to' => $this->sender->deliver($announcement)]);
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
            if ($user->role === 'student' && $announcement->school_class_id && ! $user->enrolledClasses()->whereKey($announcement->school_class_id)->exists()) {
                abort(403, 'Forbidden for this announcement.');
            }
        }
    }
}
