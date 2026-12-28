<?php

// The key of the service account: the JSON file, or that in base64. Notifications for the mobile app use the same one.
$key = trim((string) env('FIREBASE_CREDENTIALS'));

return [
    // Off: everyone signs in with the password this app keeps. RELEASE.md says what to do before turning it on.
    'sign_in' => (bool) env('FIREBASE_SIGN_IN', false),

    'default' => 'app',
    'projects' => [
        'app' => [
            'credentials' => json_decode(str_starts_with($key, '{') ? $key : (string) base64_decode($key), true),
            'cache_store' => env('FIREBASE_CACHE_STORE', 'file'), // for Google's public keys
            'http_client_options' => ['timeout' => 15],
        ],
    ],
];
