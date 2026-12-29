<?php

namespace App\Services;

use App\Models\User;
use Closure;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Kreait\Firebase\Auth\SignIn\FailedToSignIn;
use Kreait\Firebase\Contract\Auth;
use Kreait\Firebase\Exception\Auth\EmailExists;
use Kreait\Firebase\Exception\Auth\FailedToVerifyToken;
use Kreait\Firebase\Exception\Auth\RevokedIdToken;
use Kreait\Firebase\Exception\Auth\UserNotFound;
use Kreait\Firebase\Exception\InvalidArgumentException;
use Kreait\Firebase\Util;
use RuntimeException;
use Throwable;

/**
 * Firebase checks who someone is; the session after that is ours. An account with a firebase_uid has its
 * password there and only there, because Firebase also changes it without telling us, after a reset email.
 */
class FirebaseAccounts
{
    /** The name of the HTTP client that may import accounts, which the Firebase package can't do. */
    public const CLIENT = 'firebase.accounts-client';

    private const WRONG_PASSWORD = ['INVALID_LOGIN_CREDENTIALS', 'INVALID_PASSWORD', 'EMAIL_NOT_FOUND', 'INVALID_EMAIL', 'MISSING_PASSWORD', 'USER_DISABLED'];

    public function isOn(): bool
    {
        // The emulator for local tests accepts tokens that nobody signed.
        return config('firebase.sign_in') && config('firebase.projects.app.credentials') && ! (app()->isProduction() && Util::authEmulatorHost());
    }

    /**
     * Whose ID token this is, or null if it can't be trusted.
     *
     * @return array{uid: string, email: string, verified: bool, name: string, signed_in_at: int}|null
     */
    public function person(?string $idToken): ?array
    {
        if (! $idToken || ! $this->isOn()) {
            return null;
        }
        try {
            $claims = $this->firebase()->verifyIdToken($idToken, checkIfRevoked: true)->claims();
        } catch (FailedToVerifyToken|RevokedIdToken) {
            return null;
        }
        $email = mb_strtolower((string) $claims->get('email'));

        return $email === '' ? null : [
            'uid' => $claims->get('sub'),
            'email' => $email,
            'verified' => $claims->get('email_verified') === true,
            'name' => Str::limit(trim((string) $claims->get('name')) ?: Str::before($email, '@'), 255, ''),
            'signed_in_at' => (int) $claims->get('auth_time'),
        ];
    }

    public function passwordMatches(User $user, string $password): bool
    {
        return $user->firebase_uid
            ? $this->uidFor($user->email, $password) === $user->firebase_uid
            : Hash::check($password, $user->password);
    }

    /** For someone without an account. It takes just as long, so the time doesn't show who has one. */
    public function pretendToCheck(string $signInName, string $password): bool
    {
        $this->isOn() && str_contains($signInName, '@') ? $this->uidFor($signInName, $password) : Hash::make($password);

        return false;
    }

    public function setPassword(User $user, string $password): void
    {
        if ($user->firebase_uid) {
            $this->change(fn (Auth $firebase) => $firebase->updateUser($user->firebase_uid, ['password' => $password]));
        }
        $user->update(['password' => $password]);
    }

    public function emailPasswordReset(User $user): void
    {
        $this->firebase()->sendPasswordResetLink($user->email);
    }

    /** Whether they opened the link in the email, or Google vouched for the address. */
    public function isConfirmed(User $user): bool
    {
        return $this->firebase()->getUser($user->firebase_uid)->emailVerified;
    }

    /** Firebase sends the link itself. Once the address is confirmed, Google works next to the password. */
    public function emailConfirmation(User $user): void
    {
        $this->firebase()->sendEmailVerificationLink($user->email);
    }

    /**
     * Makes an account for someone the school adds. If they confirmed this address at Firebase before, for example
     * by trying Google too early, they keep that sign-in, and the school's password works there too.
     * Not for people who sign up themselves: they could choose a password for somebody else's address.
     */
    public function addForSchool(array $data): User
    {
        return tap((new User($data))->forceFill(['firebase_uid' => $this->claim($data['email'], $data['password'])]))->save();
    }

    /** The uid of whoever confirmed this address at Firebase, while no account here has it. */
    private function claim(string $email, string $password): ?string
    {
        if (! $this->isOn() || str_ends_with($email, User::PLACEHOLDER_DOMAIN)) {
            return null;
        }

        return $this->change(function (Auth $firebase) use ($email, $password): ?string {
            try {
                $person = $firebase->getUserByEmail($email);
            } catch (UserNotFound) {
                return null;
            }
            if (! $person->emailVerified || User::where('firebase_uid', $person->uid)->exists()) {
                return null; // add() makes room, or refuses
            }
            $firebase->updateUser($person->uid, ['password' => $password]);

            return $person->uid;
        });
    }

    /** Called before every save of a person, so that no way to add someone or change an email can be forgotten. */
    public function follow(User $user): void
    {
        if (! $user->isDirty('email') || $user->hasPlaceholderEmail()) {
            return;
        }
        if ($user->exists && $user->firebase_uid) {
            $this->changeEmail($user);
        } elseif (! $user->firebase_uid && $this->isOn()) {
            $user->firebase_uid = $this->add($user);
        }
    }

    /** Called before a person is deleted. */
    public function remove(User $user): void
    {
        if ($user->firebase_uid) {
            $this->change(function (Auth $firebase) use ($user) {
                try {
                    $firebase->deleteUser($user->firebase_uid);
                } catch (UserNotFound) {
                    // already gone
                }
            });
        }
    }

    /**
     * Copies someone to Firebase with the password they have now, and returns their uid there. Only the hash
     * is known here. Nobody confirmed the address yet, so it isn't marked as verified.
     */
    public function add(User $user): string
    {
        $uid = (string) Str::uuid();
        $import = function () use ($user, $uid): ?string {
            $answer = app(self::CLIENT)->request('POST', 'projects/'.config('firebase.projects.app.credentials.project_id').'/accounts:batchCreate', ['json' => [
                'hashAlgorithm' => 'BCRYPT',
                'sanityCheck' => true, // refuses an address that is already there
                'allowOverwrite' => false,
                'users' => [[
                    'localId' => $uid,
                    'email' => $user->email,
                    'emailVerified' => false,
                    'displayName' => $user->name,
                    'passwordHash' => strtr(base64_encode($user->password), '+/', '-_'),
                ]],
            ]]);

            return data_get(json_decode((string) $answer->getBody(), true), 'error.0.message');
        };

        $this->change(function (Auth $firebase) use ($import, $user) {
            if ($import() !== null) {
                $this->makeRoom($firebase, $user->email);
                $problem = $import();
                throw_if($problem !== null, RuntimeException::class, "Firebase did not take the account: $problem");
            }
        });

        return $uid;
    }

    private function changeEmail(User $user): void
    {
        $this->change(function (Auth $firebase) use ($user) {
            $new = ['email' => $user->email, 'emailVerified' => false];
            try {
                $firebase->updateUser($user->firebase_uid, $new);
            } catch (EmailExists) {
                $this->makeRoom($firebase, $user->email);
                $firebase->updateUser($user->firebase_uid, $new);
            }
        });
    }

    /** Anyone can start to sign up with someone else's address. Unless they confirmed it, that must not keep the owner out. */
    private function makeRoom(Auth $firebase, string $email): void
    {
        try {
            $other = $firebase->getUserByEmail($email);
        } catch (UserNotFound) {
            return;
        }
        if ($other->emailVerified || User::where('firebase_uid', $other->uid)->exists()) {
            throw ValidationException::withMessages(['email' => 'The email has already been taken.']);
        }
        $firebase->deleteUser($other->uid);
    }

    /** The uid of whoever has this email and password. */
    private function uidFor(string $email, string $password): ?string
    {
        try {
            return $this->firebase()->signInWithEmailAndPassword($email, $password)->firebaseUserId();
        } catch (InvalidArgumentException) {
            return null; // not an email address, or no password
        } catch (FailedToSignIn $e) {
            $reason = Str::before($e->getMessage(), ' ');
            if (in_array($reason, self::WRONG_PASSWORD, true)) {
                return null;
            }
            abort_if($reason === 'TOO_MANY_ATTEMPTS_TRY_LATER', 429, 'Too many wrong passwords. Wait a few minutes and try again.');
            $this->unavailable($e);
        }
    }

    /** Runs before we save anything, so a problem at Firebase leaves both sides as they were. */
    private function change(Closure $change): mixed
    {
        try {
            return $change($this->firebase());
        } catch (ValidationException $e) {
            throw $e;
        } catch (Throwable $e) {
            $this->unavailable($e);
        }
    }

    private function unavailable(Throwable $e): never
    {
        report($e);
        abort(503, 'The sign-in service can’t be reached. Try again in a moment.');
    }

    private function firebase(): Auth
    {
        return app(Auth::class);
    }
}
