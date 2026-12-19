<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\Conversation;
use App\Models\HelpArticle;
use App\Models\Message;
use App\Models\SupportTicket;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ChatAndNotificationController extends Controller
{
    private function authorizeParticipant(Request $request, Conversation $conversation): void
    {
        if (! $conversation->participants()->where('users.id', $request->user()->id)->exists()) {
            abort(403, 'You are not a participant in this conversation.');
        }
    }

    public function conversations(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $conversations = Conversation::whereHas('participants', fn ($q) => $q->where('users.id', $userId))
            ->with(['participants', 'messages' => fn ($q) => $q->latest()->limit(1)])
            ->latest('updated_at')
            ->get();

        return response()->json($conversations);
    }

    public function createConversation(Request $request): JsonResponse
    {
        $data = $request->validate([
            'recipient_id' => ['required', 'exists:users,id'],
            'subject' => ['nullable', 'string', 'max:255'],
            'body' => ['required', 'string'],
        ]);

        $conversation = Conversation::create(['subject' => $data['subject'] ?? null]);
        $conversation->participants()->sync(array_unique([$request->user()->id, (int) $data['recipient_id']]));

        Message::create([
            'conversation_id' => $conversation->id,
            'sender_id' => $request->user()->id,
            'body' => $data['body'],
        ]);

        return response()->json($conversation->load(['participants', 'messages']), 201);
    }

    public function messages(Request $request, Conversation $conversation): JsonResponse
    {
        $this->authorizeParticipant($request, $conversation);

        return response()->json($conversation->messages()->with('sender')->orderBy('created_at')->get());
    }

    public function sendMessage(Request $request, Conversation $conversation): JsonResponse
    {
        $this->authorizeParticipant($request, $conversation);

        $data = $request->validate([
            'body' => ['required', 'string'],
            'attachment_url' => ['nullable', 'url:http,https', 'max:500'],
        ]);

        $message = Message::create([
            'conversation_id' => $conversation->id,
            'sender_id' => $request->user()->id,
            'body' => $data['body'],
            'attachment_url' => $data['attachment_url'] ?? null,
        ]);

        $conversation->touch();

        return response()->json($message->load('sender'), 201);
    }

    public function notifications(Request $request): JsonResponse
    {
        return response()->json(
            AppNotification::where('user_id', $request->user()->id)->latest()->get()
        );
    }

    public function markNotificationRead(Request $request, AppNotification $notification): JsonResponse
    {
        if ((int) $notification->user_id !== (int) $request->user()->id) {
            return response()->json(['message' => 'Forbidden for this notification.'], 403);
        }

        $notification->update(['read_at' => now()]);

        return response()->json($notification);
    }

    public function helpArticles(): JsonResponse
    {
        return response()->json(HelpArticle::all());
    }

    public function submitTicket(Request $request): JsonResponse
    {
        $data = $request->validate([
            'topic' => ['required', 'string', 'max:120'],
            'subject' => ['required', 'string', 'max:255'],
            'message' => ['required', 'string'],
        ]);

        $ticket = SupportTicket::create([...$data, 'user_id' => $request->user()->id]);

        return response()->json($ticket, 201);
    }
}
