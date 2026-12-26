<?php

namespace App\Support;

use App\Models\User;
use Aws\Credentials\Credentials;
use Aws\Signature\S3SignatureV4;
use Closure;
use GuzzleHttp\Psr7\Request;
use Illuminate\Contracts\Database\Eloquent\CastsAttributes;
use Illuminate\Database\Eloquent\Model;

/**
 * The address of an uploaded file, or of another website. The database keeps the plain address. With
 * UPLOADS_LINK_HOURS set, people get a signed one that stops working, so the storage can be private
 * and a link that was passed on doesn't open the file for ever.
 */
class FileLink implements CastsAttributes
{
    public function get(Model $model, string $key, mixed $value, array $attributes): ?string
    {
        return self::signed($value);
    }

    public function set(Model $model, string $key, mixed $value, array $attributes): ?string
    {
        return self::plain($value);
    }

    /**
     * For a link that someone adds: only a file they uploaded themselves, or the $current one, which the
     * apps send back when something else is edited. Otherwise an expired link could be traded for a new one.
     *
     * @return array<int, mixed>
     */
    public static function rules(User $user, ?string $current = null): array
    {
        return ['url:http,https', function (string $attribute, mixed $value, Closure $fail) use ($user, $current) {
            $plain = is_string($value) ? self::plain($value) : '';
            if (mb_strlen($plain) > 255) {
                $fail('This link is too long.');
            }
            $path = self::path($plain);
            if ($path !== null && $plain !== $current && ! str_starts_with($path, "uploads/{$user->id}/")) {
                $fail('Upload this file yourself to add it.');
            }
        }];
    }

    private static function signed(?string $url): ?string
    {
        $seconds = config('filesystems.uploads_link_hours') * 3600;
        $path = $seconds > 0 ? self::path($url) : null;
        if ($path === null) {
            return $url;
        }
        // Everyone gets the same link until the next period starts, so apps don't load every picture again.
        // It works for one more period: at least that long after someone got it.
        $start = intdiv(now()->getTimestamp(), $seconds) * $seconds;

        // One person can be in an answer many times, such as the sender of every message in a chat.
        return once(fn () => self::sign($path, $start, $start + 2 * $seconds));
    }

    /** The same as Storage::temporaryUrl(), which takes too long for a list with hundreds of pictures. */
    private static function sign(string $path, int $from, int $until): string
    {
        $disk = self::disk();
        $signer = once(fn () => new S3SignatureV4('s3', $disk['region']));
        $request = new Request('GET', self::signedBase().$path);

        return (string) $signer->presign($request, new Credentials($disk['key'], $disk['secret']), $until, ['start_time' => $from])->getUri();
    }

    /** Turns a signed link back into the address that is stored. */
    private static function plain(?string $url): ?string
    {
        if ($url === null || config('filesystems.uploads_link_hours') < 1 || ! str_starts_with($url, self::signedBase())) {
            return $url;
        }

        return self::plainBase().substr(strtok($url, '?'), strlen(self::signedBase()));
    }

    /** Where the file is in our storage, or null for another website. */
    private static function path(?string $url): ?string
    {
        if ($url === null || ! str_starts_with($url, self::plainBase())) {
            return null;
        }
        $path = substr($url, strlen(self::plainBase()));

        // The only addresses that uploads get. Anything else, such as "..", is left alone.
        return preg_match('#^(uploads|avatars)/\d+(/[A-Za-z0-9_-]+)*/[A-Za-z0-9_-]+\.[A-Za-z0-9]+$#', $path) ? $path : null;
    }

    private static function plainBase(): string
    {
        return rtrim((string) self::disk()['url'], '/').'/';
    }

    private static function signedBase(): string
    {
        return rtrim((string) self::disk()['endpoint'], '/').'/'.self::disk()['bucket'].'/';
    }

    /** @return array<string, mixed> */
    private static function disk(): array
    {
        return config('filesystems.disks.'.config('filesystems.uploads'));
    }
}
