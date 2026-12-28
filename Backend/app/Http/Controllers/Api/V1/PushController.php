<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\BrowserPush;
use App\Services\FirebasePush;
use Closure;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Laravel\Sanctum\PersonalAccessToken;

class PushController extends Controller
{
    /**
     * Remembers where to send news for this device: the app sends its Firebase installation, a browser its
     * subscription. `active` tells whether news will really arrive.
     */
    public function update(Request $request, FirebasePush $firebase): JsonResponse
    {
        $data = $request->validate([
            'installation_id' => ['required_without:subscription', 'string', 'max:255', 'regex:/\A[\w:-]+\z/'],
            'subscription' => ['required_without:installation_id', 'array'],
            'subscription.endpoint' => ['required_with:subscription', 'string', 'max:2000', function (string $attribute, mixed $value, Closure $fail) {
                if (! is_string($value) || ! BrowserPush::isPushService($value)) {
                    $fail('This browser can’t receive notifications.');
                }
            }],
            'subscription.keys.p256dh' => ['required_with:subscription', 'string', 'regex:/\A[\w-]{87}=?\z/'],
            'subscription.keys.auth' => ['required_with:subscription', 'string', 'regex:/\A[\w-]{22}={0,2}\z/'],
        ]);
        $isApp = isset($data['installation_id']);
        [$column, $device] = $isApp
            ? ['app_installation_id', $data['installation_id']]
            : ['browser_subscription', json_encode(['endpoint' => $data['subscription']['endpoint'], 'keys' => $data['subscription']['keys']])];

        $user = $request->user();
        // Whoever used this device before must not have their news shown to the next person.
        PersonalAccessToken::where($column, $device)->where('tokenable_id', '!=', $user->id)->update([$column => null]);
        $user->tokens()->whereKey(data_get($user->currentAccessToken(), 'id'))->update([$column => $device]);

        return response()->json(['active' => ! $isApp || $firebase->isReady()]);
    }
}
