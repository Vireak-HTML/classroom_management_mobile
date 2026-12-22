<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class AuthController extends Controller
{
    public function register(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'role' => ['required', Rule::in(['teacher', 'student'])],
            'branch_id' => ['nullable', 'exists:branches,id'],
        ]);

        $user = User::create([
            'name' => $data['name'],
            'email' => $data['email'],
            'password' => $data['password'],
            'role' => $data['role'],
            'branch_id' => $data['branch_id'] ?? null,
        ]);

        $token = $user->createToken($this->deviceName($request))->plainTextToken;

        return response()->json(['user' => $user->load('branch'), 'token' => $token], 201);
    }

    public function login(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $user = User::with('branch')->where('email', $credentials['email'])->first();

        if (! $user || ! Hash::check($credentials['password'], $user->password)) {
            return response()->json(['message' => 'Invalid email or password.'], 401);
        }

        // TODO: Enforce 2FA challenge here once your OTP/TOTP provider is configured.
        $token = $user->createToken($this->deviceName($request))->plainTextToken;

        return response()->json(['user' => $user, 'token' => $token]);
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
        return response()->json($request->user()->load('branch'));
    }

    public function forgotPassword(Request $request): JsonResponse
    {
        $request->validate(['email' => ['required', 'email']]);
        Password::sendResetLink($request->only('email'));

        return response()->json(['message' => 'If that email exists, a reset link has been sent.']);
    }

    public function resetPassword(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'token' => ['required', 'string'],
            'email' => ['required', 'email'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $status = Password::reset($credentials, function (User $user, string $password) {
            $user->update(['password' => $password]);
            $user->tokens()->delete();
        });

        if ($status !== Password::PASSWORD_RESET) {
            return response()->json(['message' => 'This reset link is invalid or has expired.'], 422);
        }

        return response()->json(['message' => 'Password reset. You can sign in now.']);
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

        return response()->json($user->load('branch'));
    }

    public function removeAvatar(Request $request): JsonResponse
    {
        $request->user()->update(['avatar_url' => null]);

        return response()->json($request->user()->load('branch'));
    }

    private function deviceName(Request $request): string
    {
        return Str::limit($request->string('device_name')->toString() ?: ($request->userAgent() ?? 'Unknown device'), 150);
    }

    public function changePassword(Request $request): JsonResponse
    {
        $data = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $user = $request->user();
        if (! Hash::check($data['current_password'], $user->password)) {
            return response()->json(['message' => 'Current password is incorrect.'], 422);
        }

        $user->update(['password' => $data['password']]);

        // Revoke other active tokens after a password change for security
        $currentTokenId = data_get($user->currentAccessToken(), 'id');
        $user->tokens()->when($currentTokenId, fn ($q) => $q->where('id', '!=', $currentTokenId))->delete();

        return response()->json(['message' => 'Password updated successfully.']);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:255'],
            'first_name' => ['nullable', 'string', 'max:100'],
            'last_name' => ['nullable', 'string', 'max:100'],
            'email' => ['sometimes', 'email', Rule::unique('users', 'email')->ignore($user->id)],
            'phone' => ['nullable', 'string', 'max:40'],
            'avatar_url' => ['nullable', 'url:http,https', 'max:500'],
            'subject' => ['nullable', 'string', 'max:120'],
            'guardian_phone' => ['nullable', 'string', 'max:40'],
        ]);

        $user->update($data);

        return response()->json($user->fresh()->load('branch'));
    }

    public function updateTwoFactor(Request $request): JsonResponse
    {
        $data = $request->validate([
            'two_factor_enabled' => ['required', 'boolean'],
            'two_factor_method' => ['nullable', Rule::in(['authenticator', 'sms', 'email', 'backup_codes'])],
        ]);

        $request->user()->update($data);

        return response()->json($request->user()->fresh());
    }

    public function updatePreferences(Request $request): JsonResponse
    {
        $data = $request->validate([
            'appearance' => ['sometimes', Rule::in(['light', 'dark', 'system'])],
            'text_scale' => ['sometimes', 'numeric', 'between:0,1'],
            'language' => ['sometimes', Rule::in(['en', 'km', 'fr', 'es'])],
            'notification_preferences' => ['sometimes', 'array'],
        ]);

        $request->user()->update($data);

        return response()->json($request->user()->fresh());
    }
}
