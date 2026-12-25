<?php

namespace App\Support;

use App\Models\User;
use Closure;
use Illuminate\Contracts\Validation\DataAwareRule;
use Illuminate\Contracts\Validation\ValidationRule;

/**
 * The rules for every new password. Sign-in only allows a few tries, so a password is safe as long as
 * it isn't one of the first that someone would guess.
 */
class NewPassword implements DataAwareRule, ValidationRule
{
    private const TOO_EASY = 'This password is too easy to guess. Try a few unrelated words together.';

    /** Also refused with up to six digits or signs behind them, as in "Password123!". */
    private const COMMON = [
        'password', 'passw0rd', 'p@ssw0rd', 'p@ssword', 'pass', 'qwerty', 'qwertyuiop', 'asdfghjkl', 'zxcvbnm', 'qazwsx',
        '1q2w3e4r', '1q2w3e4r5t', '1q2w3e4r5t6y', '1qaz2wsx', '1qaz2wsx3edc', 'q1w2e3r4', 'abc', 'abcd', 'abcdefgh', 'iloveyou', 'iloveu',
        'sunshine', 'princess', 'football', 'baseball', 'basketball', 'superman', 'batman', 'spiderman', 'pokemon', 'naruto',
        'minecraft', 'starwars', 'monkey', 'dragon', 'shadow', 'master', 'michael', 'jennifer', 'jordan', 'charlie',
        'letmein', 'trustno', 'welcome', 'whatever', 'freedom', 'computer', 'internet', 'samsung', 'iphone', 'android',
        'google', 'facebook', 'telegram', 'liverpool', 'chelsea', 'arsenal', 'barcelona', 'realmadrid', 'manchester',
        'admin', 'administrator', 'root', 'user', 'guest', 'login', 'test', 'testing', 'demo', 'default', 'secret', 'changeme',
        'school', 'student', 'teacher', 'director', 'manager', 'classroom', 'classmaster',
        'cambodia', 'kampuchea', 'khmer', 'phnompenh', 'siemreap', 'battambang', 'angkor', 'angkorwat', 'sokha', 'bongsrey',
    ];

    private const ROWS = ['01234567890123456789', 'abcdefghijklmnopqrstuvwxyz', 'qwertyuiopasdfghjklzxcvbnm'];

    private array $data = [];

    public function __construct(private ?User $user = null) {}

    /** @return array<int, mixed> */
    public static function rules(?User $user = null): array
    {
        return ['required', 'string', 'min:8', 'max:255', new self($user)];
    }

    public function setData(array $data): static
    {
        $this->data = $data;

        return $this;
    }

    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (! is_string($value)) {
            return; // refused by the "string" rule
        }
        $text = mb_strtolower($value);
        $word = preg_replace('/[^\p{L}]{0,6}$/u', '', $text);

        if (in_array($text, self::COMMON, true) || in_array($word, self::COMMON, true)
            || count(array_unique(mb_str_split($text))) <= 2 // "aaaaaaaa", "12121212"
            || $this->isRow($text) || $this->isAboutThem($text)) {
            $fail(self::TOO_EASY);
        }
    }

    private function isRow(string $text): bool
    {
        foreach (self::ROWS as $row) {
            if (str_contains($row, $text) || str_contains(strrev($row), $text)) {
                return true;
            }
        }

        return false;
    }

    /** Their name, email, phone or student number, with little else. */
    private function isAboutThem(string $text): bool
    {
        $text = self::plain($text);
        $about = fn (string $key) => is_string($this->data[$key] ?? null) ? $this->data[$key] : (string) $this->user?->getAttribute($key);
        $known = [
            $about('name'), ...explode(' ', $about('name')), $about('first_name'), $about('last_name'), $about('first_name').$about('last_name'),
            strstr($about('email'), '@', true) ?: '', $about('phone'), $about('guardian_phone'), $about('student_code'),
        ];
        foreach (array_filter(array_map(self::plain(...), $known), fn ($part) => mb_strlen($part) >= 4) as $part) {
            if (str_contains($text, $part) && mb_strlen(str_replace($part, '', $text)) < 5) {
                return true;
            }
        }

        return false;
    }

    private static function plain(string $text): string
    {
        return preg_replace('/[^\p{L}\p{N}]/u', '', mb_strtolower($text)) ?? '';
    }
}
