<?php

namespace App\Services;

use Illuminate\Http\Client\Pool;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use RuntimeException;
use Throwable;

/** Notifications for the mobile app. Android only takes them from Google's Firebase. */
class FirebasePush
{
    /** Without the key of a Firebase project nothing is sent, and the app looks for new messages itself. */
    public function isReady(): bool
    {
        return $this->account() !== null;
    }

    /**
     * @param  array<int, string>  $installations
     * @param  array{title: string, body: string, data: array<string, scalar>}  $news
     * @return array<int, string> the installations that no longer exist
     */
    public function send(array $installations, array $news): array
    {
        $account = $this->account();
        if ($account === null || $installations === []) {
            return [];
        }
        $token = $this->accessToken($account);
        $url = "https://fcm.googleapis.com/v1/projects/{$account['project_id']}/messages:send";
        $answers = Http::pool(fn (Pool $pool) => array_map(
            fn (string $id) => $pool->as($id)->withToken($token)->timeout(15)->post($url, ['message' => ['fid' => $id, ...$this->message($news)]]),
            $installations,
        ), 20);

        $gone = [];
        $problem = null;
        foreach ($answers as $id => $answer) {
            if ($answer instanceof Throwable) {
                $problem ??= $answer;
            } elseif ($this->isGone($answer)) {
                $gone[] = (string) $id;
            } elseif ($answer->failed()) {
                $problem ??= new RuntimeException("Firebase answered {$answer->status()}: ".$answer->json('error.message'));
            }
        }
        if ($problem) {
            report($problem); // once, not for every phone
        }

        return $gone;
    }

    /** @return array<string, mixed> */
    private function message(array $news): array
    {
        $chat = $news['data']['conversation_id'] ?? null;

        return [
            'notification' => ['title' => $news['title'], 'body' => $news['body']],
            'data' => (object) array_map(strval(...), $news['data']),
            'android' => [
                'priority' => 'HIGH',
                'notification' => [
                    'channel_id' => 'news',
                    // The newest message of a chat replaces the one before it.
                    ...($chat ? ['tag' => "conversation-$chat"] : []),
                ],
            ],
        ];
    }

    private function isGone(Response $answer): bool
    {
        return $answer->status() === 404 && collect($answer->json('error.details'))->contains('errorCode', 'UNREGISTERED');
    }

    /** @return array{project_id: string, client_email: string, private_key: string}|null */
    private function account(): ?array
    {
        $key = trim((string) config('services.firebase.credentials'));
        $account = json_decode(str_starts_with($key, '{') ? $key : (string) base64_decode($key), true);

        return isset($account['project_id'], $account['client_email'], $account['private_key']) ? $account : null;
    }

    /** Google wants a signed request for a pass that works for an hour. */
    private function accessToken(array $account): string
    {
        return Cache::remember('firebase-pass:'.md5($account['client_email']), now()->addMinutes(50), function () use ($account) {
            $url = 'https://oauth2.googleapis.com/token';
            $encode = fn (string $part) => rtrim(strtr(base64_encode($part), '+/', '-_'), '=');
            $request = $encode(json_encode(['alg' => 'RS256', 'typ' => 'JWT'])).'.'.$encode(json_encode([
                'iss' => $account['client_email'],
                'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
                'aud' => $url,
                'iat' => now()->timestamp,
                'exp' => now()->addHour()->timestamp,
            ]));
            openssl_sign($request, $signature, $account['private_key'], OPENSSL_ALGO_SHA256);

            return Http::asForm()->timeout(15)->post($url, [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $request.'.'.$encode($signature),
            ])->throw()->json('access_token');
        });
    }
}
