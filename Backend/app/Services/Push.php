<?php

namespace App\Services;

use App\Models\User;
use App\Support\PortalSession;
use Illuminate\Support\Collection;
use Illuminate\Support\Str;
use Laravel\Sanctum\PersonalAccessToken;

/**
 * Sends news to the phones and browsers that asked for it once, so they don't have to keep asking.
 * A device is remembered with its sign-in: after signing out it gets nothing any more.
 */
class Push
{
    public function __construct(private FirebasePush $phones, private BrowserPush $browsers) {}

    /**
     * Runs after the answer to the current request: nobody waits for it, and what it is about is saved by then.
     *
     * @param  iterable<int>  $userIds
     * @param  array<string, scalar>  $data  what the news is about, for the app to open
     */
    public function send(iterable $userIds, string $title, ?string $body = null, array $data = []): void
    {
        $ids = collect($userIds)->unique()->values();
        if ($ids->isEmpty()) {
            return;
        }
        $news = ['title' => Str::limit($title, 100), 'body' => Str::limit((string) $body, 200), 'data' => $data];

        // One failed job of a command must not hold back what the others had to say.
        defer(fn () => rescue(fn () => $this->deliver($ids, $news)))->always(app()->runningInConsole());
    }

    /** @param  array{title: string, body: string, data: array<string, scalar>}  $news */
    private function deliver(Collection $userIds, array $news): void
    {
        $sessions = $userIds->chunk(1000)->flatMap(fn (Collection $ids) => PersonalAccessToken::with('tokenable')
            ->where('tokenable_type', (new User)->getMorphClass())->whereIn('tokenable_id', $ids)
            ->where(fn ($q) => $q->whereNotNull('app_installation_id')->orWhereNotNull('browser_subscription'))
            ->get());

        // A phone belongs to one person, so it also hears of news when they have to sign in again.
        // Other people may use the computer after them, so there it ends with the session.
        $phones = $sessions->pluck('app_installation_id')->filter()->unique()->values();
        $browsers = $sessions->filter(fn (PersonalAccessToken $s) => $s->browser_subscription && $this->isOpen($s))
            ->pluck('browser_subscription')->unique()->values();

        rescue(fn () => $this->forget('app_installation_id', $this->phones->send($phones->all(), $news)));
        rescue(fn () => $this->forget('browser_subscription', $this->browsers->send($browsers->all(), $news)));
    }

    private function isOpen(PersonalAccessToken $session): bool
    {
        $minutes = config('sanctum.expiration');

        return (! $minutes || $session->created_at->gt(now()->subMinutes($minutes))) && ! PortalSession::idleTooLong($session);
    }

    /** @param  array<int, string>  $gone  devices that removed the app or no longer want news */
    private function forget(string $column, array $gone): void
    {
        if ($gone !== []) {
            PersonalAccessToken::whereIn($column, $gone)->update([$column => null]);
        }
    }
}
