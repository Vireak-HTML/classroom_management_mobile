<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\SchoolSetting;
use App\Models\User;
use App\Notifications\SignInEmailChanged;
use App\Services\BranchPermissions;
use App\Services\BrowserPush;
use App\Services\FirebaseAccounts;
use App\Services\Notifier;
use App\Services\OneDevice;
use App\Services\PasswordCheck;
use App\Services\TwoStep;
use App\Support\NewPassword;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    /** An old Firebase sign-in must not bring back a device that was signed out here. */
    private const FIREBASE_SIGN_IN_SECONDS = 300;

    public function __construct(private BranchPermissions $permissions, private TwoStep $twoStep, private OneDevice $oneDevice, private FirebaseAccounts $firebase) {}

    /** The signed-in person, plus what the portal needs to know about a Director or manager. */
    private function profile(User $user): array
    {
        $profile = $user->load('branch')->toArray();
        if (! $user->usesPortal()) {
            return $profile;
        }
        $twoStepRequired = $user->isTwoStepRequired();

        return [
            ...$profile,
            'permissions' => (object) $this->permissions->forUser($user),
            'auto_sign_out_minutes' => SchoolSetting::autoSignOutMinutes(),
            'two_factor_mandatory' => $twoStepRequired,
            'two_factor_setup_required' => $twoStepRequired && ! $user->two_factor_enabled,
            'browser_push_key' => BrowserPush::publicKey(),
        ];
    }

    /** Students can sign up themselves. Everyone else gets their account from the school. */
    public function register(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', ...User::emailRules()],
            'password' => [...NewPassword::rules(), 'confirmed'],
            'device_id' => ['nullable', 'string', 'max:64'],
        ]);

        $user = User::create([
            'name' => $data['name'],
            'email' => $data['email'],
            'password' => $data['password'],
            'student_code' => User::newStudentCode(),
            'role' => 'student', // the branch is set when they join their first class
        ]);

        return $this->startSession($request, $user->refresh(), 201);
    }

    public function login(Request $request): JsonResponse
    {
        // Students without an email sign in with their student number.
        $credentials = $request->validate([
            'email' => ['required', 'string', 'max:255'],
            'password' => ['required', 'string'],
            'device_id' => ['nullable', 'string', 'max:64'],
        ]);

        $field = str_contains($credentials['email'], '@') ? 'email' : 'student_code';
        $user = User::where($field, $field === 'email' ? $credentials['email'] : mb_strtoupper($credentials['email']))->first();

        $valid = $user ? $this->firebase->passwordMatches($user, $credentials['password']) : $this->firebase->pretendToCheck($credentials['email'], $credentials['password']);
        if (! $valid) {
            return response()->json(['message' => 'Invalid email or password.'], 401);
        }

        return $this->continueSignIn($request, $user);
    }

    /** Signs in with Firebase's proof of who someone is, after a Google sign-in or an email and password. */
    public function loginWithFirebase(Request $request): JsonResponse
    {
        $request->validate([
            'device_id' => ['nullable', 'string', 'max:64'],
            'new_student' => ['nullable', 'boolean'], // only the student's pages may make an account
        ]);
        $person = $this->firebase->person($request->bearerToken());
        abort_if(! $person, 401, 'Sign in again.');

        // Only ever by uid: an email address alone doesn't prove whose account it is.
        $user = User::where('firebase_uid', $person['uid'])->first();
        if (! $user) {
            if (! $person['verified']) {
                return response()->json(['message' => 'Confirm your email address first. Open the link in the email we sent you.', 'email_unverified' => true], 403);
            }
            // Otherwise a teacher who picks the wrong Google account would become a student.
            abort_unless($request->boolean('new_student'), 404, 'There is no account with this email address. Ask your school to add you, or use another address.');

            return $this->startSession($request, $this->newStudent($person), 201);
        }
        abort_if($person['signed_in_at'] < now()->subSeconds(self::FIREBASE_SIGN_IN_SECONDS)->timestamp, 401, 'Sign in again.');

        // They confirmed another address at Firebase, and sign in with that one now.
        if ($person['verified'] && $person['email'] !== $user->email && ! User::where('email', $person['email'])->exists()) {
            $user->forceFill(['email' => $person['email']])->saveQuietly();
        }

        return $this->continueSignIn($request, $user);
    }

    /** Someone the school doesn't know yet, who can only be a student. */
    private function newStudent(array $person): User
    {
        try {
            return DB::transaction(fn () => User::forceCreate([
                'firebase_uid' => $person['uid'],
                'name' => $person['name'],
                'email' => $person['email'],
                'password' => Str::random(40), // never used: Firebase checks theirs
                'student_code' => User::newStudentCode(),
                'role' => 'student',
            ]))->refresh();
        } catch (UniqueConstraintViolationException) {
            // The same person a moment earlier, or an account that has this address but isn't connected to Firebase.
            return User::where('firebase_uid', $person['uid'])->first()
                ?? abort(409, 'This email already has an account. Sign in with your password, or ask your school for help.');
        }
    }

    /** After the password, or whatever else showed who this is. */
    private function continueSignIn(Request $request, User $user): JsonResponse
    {
        if ($user->needsTwoStepCode()) {
            return response()->json(['two_factor_required' => true, 'challenge' => $this->twoStep->challenge($user)]);
        }

        return $this->startSession($request, $user);
    }

    /** Finishes a sign-in that was answered with a challenge. */
    public function loginWithCode(Request $request): JsonResponse
    {
        $data = $request->validate([
            'challenge' => ['required', 'string', 'max:100'],
            'code' => ['required', 'string', 'max:20'],
            'device_id' => ['nullable', 'string', 'max:64'],
        ]);

        $user = $this->twoStep->challenged($data['challenge']);
        abort_if(! $user, 401, 'This took too long. Sign in again.');
        abort_unless($this->twoStep->check($user, $data['code']), 422, 'That code isn’t right. Try the newest code, or a backup code.');
        $this->twoStep->endChallenge($data['challenge']);

        return $this->startSession($request, $user);
    }

    private function startSession(Request $request, User $user, int $status = 200): JsonResponse
    {
        $token = $this->oneDevice->signIn($user, $this->deviceName($request), $request->input('device_id'));
        // From now on the account is in use: no more invites, and only its owner changes the email.
        if (! $user->email_verified_at) {
            $user->forceFill(['email_verified_at' => now()])->save();
        }

        return response()->json(['user' => $this->profile($user), 'token' => $token], $status);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json(['message' => 'Signed out successfully.']);
    }

    public function logoutAll(Request $request): JsonResponse
    {
        $request->user()->tokens()->delete();

        return response()->json(['message' => 'Signed out of all devices successfully.']);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json($this->profile($request->user()));
    }

    public function forgotPassword(Request $request): JsonResponse
    {
        $request->validate(['email' => ['required', 'email']]);
        // After the answer, because an error or a wait here would show which addresses have an account
        defer(fn () => rescue(function () use ($request) {
            $user = User::where('email', $request->input('email'))->first();
            if ($user?->firebase_uid) {
                RateLimiter::attempt("reset-email:{$user->id}", 3, fn () => $this->firebase->emailPasswordReset($user), 3600);
            } else {
                Password::sendResetLink($request->only('email'));
            }
        }));

        return response()->json(['message' => 'If that email exists, a reset link has been sent.']);
    }

    public function resetPassword(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'token' => ['required', 'string'],
            'email' => ['required', 'email'],
            'password' => [...NewPassword::rules(), 'confirmed'],
        ]);

        // The same page finishes an invite and a forgotten password.
        $broker = Password::broker($request->boolean('invite') ? 'invites' : 'users');
        $status = $broker->reset($credentials, function (User $user, string $password) {
            $this->firebase->setPassword($user, $password);
            $user->forceFill(['email_verified_at' => $user->email_verified_at ?? now()])->save();
            $user->tokens()->delete();
        });

        if ($status !== Password::PASSWORD_RESET) {
            return response()->json(['message' => 'This link is invalid or has expired. Ask for a new one.'], 422);
        }

        $user = User::where('email', $credentials['email'])->first();

        // Tells the page where this person signs in, and with what: a student may have no email.
        return response()->json(['message' => 'Password saved. You can sign in now.', 'role' => $user->role, 'sign_in' => $user->signInName()]);
    }

    /** Active sessions list on the Security settings screen. */
    public function sessions(Request $request): JsonResponse
    {
        $currentId = data_get($request->user()->currentAccessToken(), 'id');

        return response()->json(
            $request->user()->tokens()
                ->where(fn ($q) => $q->whereNull('expires_at')->orWhere('expires_at', '>', now()))
                ->latest('last_used_at')->get()
                ->map(fn ($token) => [
                    'id' => $token->id,
                    'device' => $token->name,
                    'last_active_at' => $token->last_used_at ?? $token->created_at,
                    'is_current' => $token->id === $currentId,
                ])
        );
    }

    public function updateAvatar(Request $request): JsonResponse
    {
        $request->validate(['photo' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120']]);

        $user = $request->user();
        $disk = config('filesystems.uploads');
        $path = $request->file('photo')->store("avatars/{$user->id}", $disk);
        abort_if($path === false, 500, 'The photo could not be stored.');
        $user->update(['avatar_url' => Storage::disk($disk)->url($path)]);
        $this->deletePhotos($user, except: $path);

        return response()->json($user->load('branch'));
    }

    public function removeAvatar(Request $request): JsonResponse
    {
        $request->user()->update(['avatar_url' => null]);
        $this->deletePhotos($request->user());

        return response()->json($request->user()->load('branch'));
    }

    /** Someone who removes a photo expects it to be gone, also for people who still have its link. */
    private function deletePhotos(User $user, ?string $except = null): void
    {
        $disk = Storage::disk(config('filesystems.uploads'));
        rescue(fn () => $disk->delete(array_diff($disk->files("avatars/{$user->id}"), [$except])));
    }

    private function deviceName(Request $request): string
    {
        return Str::limit($request->string('device_name')->toString() ?: ($request->userAgent() ?? 'Unknown device'), 150);
    }

    public function changePassword(Request $request, PasswordCheck $check): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => [...NewPassword::rules($user), 'confirmed'],
        ]);

        if (! $check->matches($user, $data['current_password'])) {
            return response()->json(['message' => 'Current password is incorrect.'], 422);
        }

        $this->firebase->setPassword($user, $data['password']);

        // Revoke other active tokens after a password change for security
        $currentTokenId = data_get($user->currentAccessToken(), 'id');
        $user->tokens()->when($currentTokenId, fn ($q) => $q->where('id', '!=', $currentTokenId))->delete();

        return response()->json(['message' => 'Password updated successfully.']);
    }

    public function updateProfile(Request $request, PasswordCheck $check, Notifier $notifier): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:255'],
            'first_name' => ['nullable', 'string', 'max:100'],
            'last_name' => ['nullable', 'string', 'max:100'],
            'email' => ['sometimes', ...($request->input('email') === $user->email ? [] : User::emailRules($user))],
            'current_password' => ['nullable', 'string'],
            'phone' => ['nullable', 'string', 'max:40'],
            'subject' => ['nullable', 'string', 'max:120'],
            'guardian_phone' => ['nullable', 'string', 'max:40'],
        ]);

        // Whoever controls the email can reset the password, so an unlocked phone must not be enough to change it.
        $oldEmail = $user->email;
        $newEmail = ($data['email'] ?? $oldEmail) !== $oldEmail;
        if ($newEmail && ! $check->matches($user, $data['current_password'] ?? '')) {
            $message = empty($data['current_password']) ? 'Enter your password to change your email.' : 'Your password is incorrect.';
            throw ValidationException::withMessages(['current_password' => $message]);
        }
        unset($data['current_password']);

        $hadEmail = ! $user->hasPlaceholderEmail();
        $user->update($data);
        if ($newEmail && $user->role === 'branch_manager') {
            // The page of their branch shows how to reach them
            $user->branch()->whereRaw('LOWER(manager_email) = ?', [mb_strtolower($oldEmail)])->update(['manager_email' => $user->email]);
        }
        if ($newEmail && $hadEmail) {
            $notifier->email(Notification::route('mail', $oldEmail), new SignInEmailChanged);
        }

        return response()->json($user->fresh()->load('branch'));
    }

    public function updatePreferences(Request $request): JsonResponse
    {
        $data = $request->validate([
            'appearance' => ['sometimes', Rule::in(['light', 'dark', 'system'])],
            'text_scale' => ['sometimes', 'numeric', 'between:0,1'],
            'language' => ['sometimes', Rule::in(['en', 'km', 'fr', 'es'])],
            'notification_preferences' => ['sometimes', 'array', 'max:20'],
            'notification_preferences.*' => ['boolean'],
        ]);

        $request->user()->update($data);

        return response()->json($request->user()->fresh());
    }
}
