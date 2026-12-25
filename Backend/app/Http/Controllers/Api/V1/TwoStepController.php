<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\PasswordCheck;
use App\Services\TwoStep;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Two-step verification of the signed-in Director or manager. */
class TwoStepController extends Controller
{
    private const WRONG_CODE = 'That code isn’t right. Check the time on your phone and try the newest code.';

    public function __construct(private TwoStep $twoStep) {}

    private function code(Request $request): string
    {
        return $request->validate(['code' => ['required', 'string', 'max:20']])['code'];
    }

    public function start(Request $request, PasswordCheck $check): JsonResponse
    {
        $data = $request->validate(['password' => ['required', 'string']]);
        $user = $request->user();
        abort_if($user->two_factor_enabled, 422, 'Two-step verification is already on.');
        // An unlocked computer must not be enough to lock its owner out.
        abort_unless($check->matches($user, $data['password']), 422, 'Your password is incorrect.');

        return response()->json($this->twoStep->start($user));
    }

    public function confirm(Request $request): JsonResponse
    {
        $code = $this->code($request);
        $user = $request->user();
        abort_if($user->two_factor_enabled, 422, 'Two-step verification is already on.');
        $backupCodes = $this->twoStep->confirm($user, $code);
        abort_if($backupCodes === null, 422, self::WRONG_CODE);

        // Other devices got in with only a password.
        $user->tokens()->whereKeyNot(data_get($user->currentAccessToken(), 'id'))->delete();

        return response()->json(['backup_codes' => $backupCodes]);
    }

    public function newBackupCodes(Request $request): JsonResponse
    {
        $this->checkCode($request);

        return response()->json(['backup_codes' => $this->twoStep->newBackupCodes($request->user())]);
    }

    public function turnOff(Request $request): JsonResponse
    {
        abort_if($request->user()->isTwoStepRequired(), 403, 'Your school requires two-step verification, so it can’t be turned off.');
        $this->checkCode($request);
        $this->twoStep->turnOff($request->user());

        return response()->json(['message' => 'Two-step verification is off.']);
    }

    private function checkCode(Request $request): void
    {
        $code = $this->code($request);
        abort_unless($request->user()->two_factor_enabled, 422, 'Two-step verification is off.');
        abort_unless($this->twoStep->check($request->user(), $code), 422, self::WRONG_CODE);
    }
}
