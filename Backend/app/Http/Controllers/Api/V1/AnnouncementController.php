<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Announcement;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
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

        return response()->json($query->latest()->get());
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

        return response()->json($announcement, 201);
    }

    public function show(Request $request, Announcement $announcement): JsonResponse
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

        return response()->json($announcement);
    }
}
