<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\Approval;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ApprovalController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $status = $request->query('status');
        $user = $request->user();

        $approvals = Approval::with(['branch', 'requester'])
            ->when($user->role === 'branch_manager', fn ($q) => $q->where('branch_id', $user->branch_id))
            ->when($status && $status !== 'all', fn ($q) => $q->where('status', $status))
            ->latest()
            ->get();

        return response()->json($approvals);
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'branch_id' => ['required', 'exists:branches,id'],
            'type' => ['required', Rule::in(['hire', 'class', 'leave', 'budget', 'schedule'])],
            'title' => ['required', 'string', 'max:255'],
            'position_or_subject' => ['nullable', 'string', 'max:255'],
            'needed_from' => ['nullable', 'date'],
            'needed_until' => ['nullable', 'date', 'after_or_equal:needed_from'],
            // The teacher a leave request is about
            'staff_id' => ['nullable', Rule::exists('users', 'id')->where('branch_id', $request->input('branch_id'))->whereIn('role', ['teacher', 'branch_manager', 'staff'])],
            'reason' => ['nullable', 'string'],
            'classes_affected' => ['nullable', 'integer', 'min:0'],
            'amount' => ['nullable', 'numeric', 'min:0'],
        ]);

        if ($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $data['branch_id']) {
            return response()->json(['message' => 'You can only submit requests for your own branch.'], 403);
        }

        $approval = Approval::create([
            ...$data,
            'requested_by' => $user->id,
            'status' => 'pending',
        ]);

        return response()->json($approval->load(['branch', 'requester']), 201);
    }

    private function notifyRequester(Approval $approval): void
    {
        $outcome = match ($approval->status) {
            'approved' => 'Approved',
            'rejected' => 'Rejected',
            default => 'More information needed',
        };

        AppNotification::create([
            'user_id' => $approval->requested_by,
            'type' => 'approval',
            'title' => "{$outcome}: {$approval->title}",
            'body' => $approval->director_note ?? 'The School Director reviewed your request.',
            'data' => ['approval_id' => $approval->id],
        ]);
    }

    public function approve(Request $request, Approval $approval): JsonResponse
    {
        if (! in_array($approval->status, ['pending', 'needs_info'], true)) {
            return response()->json(['message' => 'This request has already been finalized.'], 422);
        }

        $data = $request->validate(['director_note' => ['nullable', 'string']]);
        $approval->update([
            'status' => 'approved',
            'reviewed_by' => $request->user()->id,
            'director_note' => $data['director_note'] ?? null,
            'reviewed_at' => now(),
        ]);

        $this->notifyRequester($approval);

        return response()->json($approval->load(['branch', 'requester']));
    }

    public function reject(Request $request, Approval $approval): JsonResponse
    {
        if (! in_array($approval->status, ['pending', 'needs_info'], true)) {
            return response()->json(['message' => 'This request has already been finalized.'], 422);
        }

        $data = $request->validate(['director_note' => ['required', 'string']]);
        $approval->update([
            'status' => 'rejected',
            'reviewed_by' => $request->user()->id,
            'director_note' => $data['director_note'],
            'reviewed_at' => now(),
        ]);

        $this->notifyRequester($approval);

        return response()->json($approval->load(['branch', 'requester']));
    }

    public function askInfo(Request $request, Approval $approval): JsonResponse
    {
        if (! in_array($approval->status, ['pending', 'needs_info'], true)) {
            return response()->json(['message' => 'This request has already been finalized.'], 422);
        }

        $data = $request->validate(['director_note' => ['required', 'string']]);
        $approval->update([
            'status' => 'needs_info',
            'reviewed_by' => $request->user()->id,
            'director_note' => $data['director_note'],
            'reviewed_at' => now(),
        ]);

        $this->notifyRequester($approval);

        return response()->json($approval->load(['branch', 'requester']));
    }
}
