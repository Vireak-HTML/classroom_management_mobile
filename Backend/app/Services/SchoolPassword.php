<?php

namespace App\Services;

use App\Models\User;
use App\Support\NewPassword;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/** Lets the school choose a new password for someone who forgot theirs, for example while no emails can be sent. */
class SchoolPassword
{
    public function __construct(private PasswordCheck $check, private Notifier $notifier, private FirebaseAccounts $firebase) {}

    public function respond(Request $request, User $person): JsonResponse
    {
        $user = $request->user();
        abort_if($person->is($user), 422, 'Change your own password under Settings, Security.');
        $data = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => NewPassword::rules($person),
        ]);
        // This opens someone's account, so a computer that was left signed in must not be enough.
        if (! $this->check->matches($user, $data['current_password'])) {
            throw ValidationException::withMessages(['current_password' => 'Your password is incorrect.']);
        }

        DB::transaction(function () use ($person, $data, $user) {
            $this->firebase->setPassword($person, $data['password']);
            $person->tokens()->delete();
            // They see who did it, in case nobody asked for this.
            $this->notifier->send([$person->id], 'security', 'Your password was changed by the school',
                "{$user->name} chose a new password for you. You can change it in your settings. If you didn’t ask for this, tell your school.");
        });

        return response()->json(['message' => 'The new password was saved.', 'sign_in' => $person->signInName()]);
    }
}
