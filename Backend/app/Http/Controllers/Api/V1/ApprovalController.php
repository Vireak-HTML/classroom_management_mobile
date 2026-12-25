<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Approval;
use App\Models\User;
use App\Notifications\PortalEmail;
use App\Services\Notifier;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * Requests from Branch Managers: pending → approved or rejected. The Director can ask for more
 * information (needs_info), and the manager's reply makes the request pending again.
 */
class ApprovalController extends Controller
{
    public function __construct(private Notifier $notifier) {}

    public function index(Request $request): JsonResponse
    {
        $status = $request->validate(['status' => ['nullable', 'in:all,pending,needs_info,approved,rejected']])['status'] ?? null;
        $user = $request->user();

        $approvals = Approval::with(['branch', 'requester:id,name,role', 'staff:id,name'])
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
            'branch_id' => ['required', 'integer', 'exists:branches,id'],
            'type' => ['required', Rule::in(['hire', 'class', 'leave', 'budget', 'schedule'])],
            'title' => ['required', 'string', 'max:255'],
            'position_or_subject' => ['nullable', 'string', 'max:255'],
            'needed_from' => ['nullable', 'date'],
            'needed_until' => ['bail', 'nullable', 'string', 'date', 'after_or_equal:needed_from'],
            // The teacher a leave request is about
            'staff_id' => ['nullable', 'integer', Rule::exists('users', 'id')->where('branch_id', $request->input('branch_id'))->whereIn('role', ['teacher', 'branch_manager', 'staff'])],
            'reason' => ['nullable', 'string', 'max:5000'],
            'classes_affected' => ['nullable', 'integer', 'between:0,1000'],
            'amount' => ['nullable', 'numeric', 'between:0,9999999999'],
        ]);

        if ($user->role === 'branch_manager' && (int) $user->branch_id !== (int) $data['branch_id']) {
            return response()->json(['message' => 'You can only submit requests for your own branch.'], 403);
        }

        $approval = Approval::create([
            ...$data,
            'requested_by' => $user->id,
            'status' => 'pending',
        ]);
        $this->notifyDirectors($approval, 'New request');

        return response()->json($approval->load(['branch', 'requester:id,name,role', 'staff:id,name']), 201);
    }

    /** Answers the Director's question and puts the request back in their queue. */
    public function reply(Request $request, Approval $approval): JsonResponse
    {
        $user = $request->user();
        abort_if($user->role === 'branch_manager' && (int) $approval->branch_id !== (int) $user->branch_id, 403, 'Forbidden for this request.');
        if ($approval->status !== 'needs_info') {
            return response()->json(['message' => 'This request is not waiting for an answer.'], 422);
        }

        $data = $request->validate(['requester_reply' => ['required', 'string', 'max:2000']]);
        $approval->update([...$data, 'status' => 'pending']);
        $this->notifyDirectors($approval, 'Answer received');

        return response()->json($approval->load(['branch', 'requester:id,name,role', 'staff:id,name']));
    }

    public function approve(Request $request, Approval $approval): JsonResponse
    {
        return $this->decide($request, $approval, 'approved', noteRequired: false);
    }

    public function reject(Request $request, Approval $approval): JsonResponse
    {
        return $this->decide($request, $approval, 'rejected');
    }

    public function askInfo(Request $request, Approval $approval): JsonResponse
    {
        return $this->decide($request, $approval, 'needs_info');
    }

    private function decide(Request $request, Approval $approval, string $status, bool $noteRequired = true): JsonResponse
    {
        $user = $request->user();
        if ($user->role === 'branch_manager') {
            abort_if((int) $approval->branch_id !== (int) $user->branch_id, 403, 'Forbidden for this request.');
            abort_if((int) $approval->requested_by === (int) $user->id, 403, 'You cannot decide on your own request.');
        }
        if (! in_array($approval->status, ['pending', 'needs_info'], true)) {
            return response()->json(['message' => 'This request has already been finalized.'], 422);
        }

        $data = $request->validate(['director_note' => [$noteRequired ? 'required' : 'nullable', 'string', 'max:2000']]);
        $approval->update([
            'status' => $status,
            'reviewed_by' => $user->id,
            'director_note' => $data['director_note'] ?? null,
            'reviewed_at' => now(),
            // A new question needs a new answer
            ...($status === 'needs_info' ? ['requester_reply' => null] : []),
        ]);

        $outcome = ['approved' => 'Approved', 'rejected' => 'Rejected', 'needs_info' => 'More information needed'][$status];
        $this->notifier->send([$approval->requested_by], 'approval', "{$outcome}: {$approval->title}",
            $approval->director_note ?? 'The School Director reviewed your request.', ['approval_id' => $approval->id]);

        return response()->json($approval->load(['branch', 'requester:id,name,role', 'staff:id,name']));
    }

    private function notifyDirectors(Approval $approval, string $heading): void
    {
        $directors = User::where('role', 'school_director')->whereKeyNot($approval->requested_by)->get();
        $from = "{$approval->requester->name}, {$approval->branch->name}";
        $this->notifier->send($directors->pluck('id'), 'approval_request', "{$heading}: {$approval->title}", "From {$from}.", ['approval_id' => $approval->id]);

        $byEmail = $directors->filter(fn (User $d) => $this->notifier->wants($d, 'branch_request_email'));
        if ($byEmail->isNotEmpty()) {
            $this->notifier->email($byEmail, new PortalEmail(
                "{$heading}: {$approval->title}",
                array_filter(["{$from} is waiting for your decision.", $approval->requester_reply ?? $approval->reason]),
                'Review the request', '/director/approvals',
            ));
        }
    }
}
