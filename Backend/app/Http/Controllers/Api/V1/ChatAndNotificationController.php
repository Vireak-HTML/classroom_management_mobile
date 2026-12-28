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
use App\Notifications\SupportRequest;
use App\Services\Notifier;
use App\Services\Push;
use App\Support\FileLink;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class ChatAndNotificationController extends Controller
{
    public function __construct(private Push $push) {}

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
            ->with(['participants:users.id,name,avatar_url,role', 'messages' => $this->newest(...)])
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
            'recipient_id' => ['required_without:school_class_id', 'prohibits:school_class_id', 'integer', 'exists:users,id'],
            'school_class_id' => ['required_without:recipient_id', 'integer', 'exists:school_classes,id'],
            'subject' => ['nullable', 'string', 'max:255'],
            'body' => ['required', 'string', 'max:5000'],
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
            // One conversation per pair of people, however often they write to each other.
            $user = $request->user();
            $recipientId = (int) $data['recipient_id'];
            $conversation = Conversation::whereNull('school_class_id')
                ->has('participants', 2)
                ->whereHas('participants', fn ($q) => $q->where('users.id', $user->id))
                ->whereHas('participants', fn ($q) => $q->where('users.id', $recipientId))
                ->first();
            if (! $conversation) {
                abort_unless($this->contactsOf($user)->whereKey($recipientId)->exists(), 403, 'You can only write to people in your classes or branch.');
                $conversation = Conversation::create(['subject' => $data['subject'] ?? null]);
                $conversation->participants()->sync([$user->id, $recipientId]);
            }
        }

        $message = Message::create([
            'conversation_id' => $conversation->id,
            'sender_id' => $request->user()->id,
            'body' => $data['body'],
        ]);

        $conversation->touch();
        $this->pushMessage($message, $request->user());

        return response()->json($conversation->load(['participants:users.id,name,avatar_url,role', 'messages' => $this->newest(...)]), 201);
    }

    /** Tells everyone else in the conversation, so an open chat doesn't have to keep asking. */
    private function pushMessage(Message $message, User $sender): void
    {
        $conversation = $message->conversation;
        $others = $conversation->participants()->whereKeyNot($sender->id)->pluck('users.id');
        $title = $conversation->school_class_id ? "{$sender->name} · {$conversation->subject}" : $sender->name;
        $this->push->send($others, $title, $message->body, ['type' => 'message', 'conversation_id' => $conversation->id]);
    }

    /** Only the last message, which is what the inbox shows of a conversation. */
    private function newest(Relation $messages): void
    {
        $messages->latest()->latest('id')->limit(1);
    }

    /** The people someone may start a conversation with. */
    private function contactsOf(User $user): Builder
    {
        $people = User::whereKeyNot($user->id);

        return match ($user->role) {
            'teacher' => $people->whereHas('enrolledClasses', fn ($c) => $c->where('teacher_id', $user->id)),
            'student' => $people->where(fn ($p) => $p
                ->whereHas('teachingClasses.students', fn ($s) => $s->where('users.id', $user->id))
                ->orWhereHas('enrolledClasses.students', fn ($s) => $s->where('users.id', $user->id))),
            'school_director' => $people->whereIn('role', ['branch_manager', 'teacher', 'staff']),
            default => $people->where('branch_id', $user->branch_id ?? 0)->whereIn('role', ['branch_manager', 'teacher', 'staff']),
        };
    }

    private function searchText(Request $request): string
    {
        return mb_strtolower(trim($request->validate(['q' => ['nullable', 'string', 'max:100']])['q'] ?? ''));
    }

    /** People and classes offered on the New Message screen. */
    public function contacts(Request $request): JsonResponse
    {
        $user = $request->user();
        $q = $this->searchText($request);
        $matches = fn ($query) => $query->when($q !== '', fn ($sub) => $sub->whereRaw('LOWER(name) LIKE ?', ["%{$q}%"]));

        return response()->json([
            'classes' => $user->role === 'teacher'
                ? $matches($user->teachingClasses())->withCount('students')->orderBy('name')->get(['id', 'name', 'teacher_id'])
                : [],
            'people' => $matches($this->contactsOf($user))->orderBy('name')->take(50)->get(['id', 'name', 'avatar_url', 'role']),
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
        $after = $request->validate(['after' => ['nullable', 'integer', 'min:0']])['after'] ?? null;
        $messages = $conversation->messages()->with('sender:id,name,avatar_url,role')->take(500);

        // An open chat asks every few seconds, and only for what came after a message it already has.
        // The oldest of those come first, so after a long break nothing in between is skipped.
        return response()->json($after === null
            ? $messages->latest()->latest('id')->get()->reverse()->values()
            : $messages->where('id', '>', $after)->orderBy('id')->get());
    }

    public function sendMessage(Request $request, Conversation $conversation): JsonResponse
    {
        $this->authorizeParticipant($request, $conversation);

        $data = $request->validate([
            'body' => ['required', 'string', 'max:5000'],
            'attachment_url' => ['nullable', ...FileLink::rules($request->user())],
        ]);

        $message = Message::create([
            'conversation_id' => $conversation->id,
            'sender_id' => $request->user()->id,
            'body' => $data['body'],
            'attachment_url' => $data['attachment_url'] ?? null,
        ]);

        $conversation->touch();
        $this->pushMessage($message, $request->user());

        return response()->json($message->load('sender:id,name,avatar_url,role'), 201);
    }

    public function notifications(Request $request): JsonResponse
    {
        return response()->json(
            AppNotification::where('user_id', $request->user()->id)->latest()->latest('id')->take(200)->get()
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
        $q = $this->searchText($request);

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

    /** Kept, and passed on to every School Director so that somebody can answer it. */
    public function submitTicket(Request $request, Notifier $notifier): JsonResponse
    {
        $data = $request->validate([
            'topic' => ['required', 'string', 'max:120'],
            'subject' => ['required', 'string', 'max:255'],
            'message' => ['required', 'string', 'max:5000'],
        ]);

        $user = $request->user();
        $ticket = SupportTicket::create([...$data, 'user_id' => $user->id]);

        $directors = User::where('role', 'school_director')->get();
        $notifier->send($directors->pluck('id'), 'support', "Help request: {$ticket->subject}", Str::limit("{$user->name} ({$ticket->topic}): {$ticket->message}", 500), ['ticket_id' => $ticket->id]);
        foreach ($directors as $director) {
            $notifier->email($director, new SupportRequest($ticket, $user));
        }

        return response()->json($ticket, 201);
    }
}
