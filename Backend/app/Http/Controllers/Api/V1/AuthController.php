<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Password;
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

        $token = $user->createToken('classmaster-app')->plainTextToken;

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
        $token = $user->createToken('classmaster-app')->plainTextToken;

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
