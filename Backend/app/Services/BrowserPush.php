<?php

namespace App\Services;

use GuzzleHttp\Psr7\HttpFactory;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Str;
use Minishlink\WebPush\Subscription;
use Minishlink\WebPush\WebPush;
use Psr\Http\Client\ClientInterface;
use RuntimeException;

/**
 * Notifications for the portal, through the push service of each browser. They are encrypted for that
 * one browser, so the service in between can't read them.
 */
class BrowserPush
{
    /** Chrome and Edge, Firefox, Safari, and older versions of Edge. */
    private const SERVICES = ['.googleapis.com', '.google.com', '.push.services.mozilla.com', '.push.apple.com', '.notify.windows.com'];

    public function __construct(private ClientInterface $client) {}

    /** The browser says where to send its news. Anywhere else, this server could be made to call other computers. */
    public static function isPushService(string $url): bool
    {
        $parts = parse_url($url);

        return is_array($parts) && ($parts['scheme'] ?? '') === 'https' && ! isset($parts['port']) && ! isset($parts['user'])
            && Str::endsWith(strtolower($parts['host'] ?? ''), self::SERVICES);
    }

    /**
     * @param  array<int, string>  $subscriptions  as the browser made them, in JSON
     * @param  array{title: string, body: string, data: array<string, scalar>}  $news
     * @return array<int, string> the subscriptions that no longer exist
     */
    public function send(array $subscriptions, array $news): array
    {
        if ($subscriptions === []) {
            return [];
        }
        $factory = new HttpFactory;
        $service = new WebPush(
            ['VAPID' => ['subject' => preg_replace('#^http://#', 'https://', config('app.frontend_url')), ...self::keys()]],
            ['TTL' => 24 * 60 * 60, 'urgency' => 'high'],
            $this->client, $factory, $factory,
        );
        $text = json_encode(['title' => $news['title'], 'body' => $news['body']]);

        return array_values(array_filter($subscriptions, fn (string $json) => rescue(function () use ($service, $json, $text) {
            $report = $service->sendOneNotification(Subscription::create([...json_decode($json, true), 'contentEncoding' => 'aes128gcm']), $text);
            if (! $report->isSuccess() && ! $report->isSubscriptionExpired()) {
                throw new RuntimeException('Browser push failed: '.$report->getReason());
            }

            return $report->isSubscriptionExpired();
        }, false)));
    }

    /** A browser only takes news that is signed with the key it was given when it subscribed. */
    public static function publicKey(): string
    {
        return self::keys()['publicKey'];
    }

    /**
     * Made from APP_KEY, so there is nothing to set up or to store. With another APP_KEY the portal
     * notices the new public key and subscribes again.
     *
     * @return array{publicKey: string, privateKey: string}
     */
    private static function keys(): array
    {
        return once(function () {
            $secret = hash_hkdf('sha256', Crypt::getKey(), 32, 'classmaster browser push');
            // A P-256 private key as RFC 5915 writes it, without the public half: OpenSSL works that out.
            $der = hex2bin('30310201010420').$secret.hex2bin('a00a06082a8648ce3d030107');
            $pem = "-----BEGIN EC PRIVATE KEY-----\n".chunk_split(base64_encode($der), 64, "\n").'-----END EC PRIVATE KEY-----';
            ['x' => $x, 'y' => $y] = openssl_pkey_get_details(openssl_pkey_get_private($pem))['ec'];
            $encode = fn (string $key) => rtrim(strtr(base64_encode($key), '+/', '-_'), '=');

            return [
                'publicKey' => $encode("\x04".str_pad($x, 32, "\0", STR_PAD_LEFT).str_pad($y, 32, "\0", STR_PAD_LEFT)),
                'privateKey' => $encode($secret),
            ];
        });
    }
}
