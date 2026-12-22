<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\Conversation;
use App\Models\HelpArticle;
use App\Models\Message;
use App\Models\SchoolClass;
use App\Models\SupportTicket;
use App\Models\User;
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
            ->with(['participants:users.id,name,avatar_url,role', 'messages' => fn ($q) => $q->latest()->limit(1)])
            ->withCount(['messages as unread_count' => fn ($q) => $q
                ->where('sender_id', '!=', $userId)
                ->whereNotExists(fn ($read) => $read->from('conversation_participants')
                    ->whereColumn('conversation_participants.conversation_id', 'messages.conversation_id')
                    ->where('conversation_participants.user_id', $userId)
                    ->whereColumn('conversation_participants.last_read_at', '>=', 'messages.created_at'))])
            ->latest('updated_at')
            ->get();

        return response()->json($conversations);
    }

    public function createConversation(Request $request): JsonResponse
    {
        $data = $request->validate([
            'recipient_id' => ['required_without:school_class_id', 'prohibits:school_class_id', 'exists:users,id'],
            'school_class_id' => ['required_without:recipient_id', 'exists:school_classes,id'],
            'subject' => ['nullable', 'string', 'max:255'],
            'body' => ['required', 'string'],
        ]);

        if (isset($data['school_class_id'])) {
            // Class group: one conversation per class, kept in step with the roster.
            $schoolClass = SchoolClass::findOrFail($data['school_class_id']);
            abort_unless($schoolClass->isManagedBy($request->user()), 403, 'Only the class teacher can message the whole class.');
            $conversation = Conversation::firstOrCreate(
                ['school_class_id' => $schoolClass->id],
                ['subject' => $data['subject'] ?? $schoolClass->name],
            );
            $conversation->participants()->sync(
                $schoolClass->students()->pluck('users.id')->push($schoolClass->teacher_id, $request->user()->id)->unique()->all()
            );
        } else {
            $conversation = Conversation::create(['subject' => $data['subject'] ?? null]);
            $conversation->participants()->sync(array_unique([$request->user()->id, (int) $data['recipient_id']]));
        }

        Message::create([
            'conversation_id' => $conversation->id,
            'sender_id' => $request->user()->id,
            'body' => $data['body'],
        ]);

        $conversation->touch();

        return response()->json($conversation->load(['participants:users.id,name,avatar_url,role', 'messages']), 201);
    }

    /** People and classes offered on the New Message screen. */
    public function contacts(Request $request): JsonResponse
    {
        $user = $request->user();
        $q = mb_strtolower(trim((string) $request->query('q', '')));
        $matches = fn ($query) => $query->when($q !== '', fn ($sub) => $sub->whereRaw('LOWER(name) LIKE ?', ["%{$q}%"]));
        $people = User::whereKeyNot($user->id);

        match ($user->role) {
            'teacher' => $people->whereHas('enrolledClasses', fn ($c) => $c->where('teacher_id', $user->id)),
            'student' => $people->where(fn ($p) => $p
                ->whereHas('teachingClasses.students', fn ($s) => $s->where('users.id', $user->id))
                ->orWhereHas('enrolledClasses.students', fn ($s) => $s->where('users.id', $user->id))),
            'school_director' => $people->whereIn('role', ['branch_manager', 'teacher', 'staff']),
            default => $people->where('branch_id', $user->branch_id ?? 0)->whereIn('role', ['branch_manager', 'teacher', 'staff']),
        };

        return response()->json([
            'classes' => $user->role === 'teacher'
                ? $matches($user->teachingClasses())->withCount('students')->orderBy('name')->get(['id', 'name', 'teacher_id'])
                : [],
            'people' => $matches($people)->orderBy('name')->take(50)->get(['id', 'name', 'avatar_url', 'role']),
        ]);
    }

    public function markConversationRead(Request $request, Conversation $conversation): JsonResponse
    {
        $this->authorizeParticipant($request, $conversation);
        $conversation->participants()->updateExistingPivot($request->user()->id, ['last_read_at' => now()]);

        return response()->json(['message' => 'Conversation marked as read.']);
    }

    public function messages(Request $request, Conversation $conversation): JsonResponse
    {
        $this->authorizeParticipant($request, $conversation);

        return response()->json($conversation->messages()->with('sender:id,name,avatar_url,role')->orderBy('created_at')->get());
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

        return response()->json($message->load('sender:id,name,avatar_url,role'), 201);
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

    public function markAllNotificationsRead(Request $request): JsonResponse
    {
        $updated = AppNotification::where('user_id', $request->user()->id)->whereNull('read_at')->update(['read_at' => now()]);

        return response()->json(['marked_read' => $updated]);
    }

    public function helpArticles(Request $request): JsonResponse
    {
        $q = mb_strtolower(trim((string) $request->query('q', '')));

        return response()->json(HelpArticle::when($q !== '', fn ($query) => $query->where(fn ($match) => $match
            ->whereRaw('LOWER(title) LIKE ?', ["%{$q}%"])
            ->orWhereRaw('LOWER(content) LIKE ?', ["%{$q}%"])))->orderByDesc('helpful_count')->orderBy('id')->get());
    }

    public function helpArticle(HelpArticle $helpArticle): JsonResponse
    {
        return response()->json($helpArticle);
    }

    public function helpArticleFeedback(Request $request, HelpArticle $helpArticle): JsonResponse
    {
        $data = $request->validate(['helpful' => ['required', 'boolean']]);
        $helpArticle->increment($data['helpful'] ? 'helpful_count' : 'not_helpful_count');

        return response()->json(['message' => 'Thanks for your feedback.']);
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
