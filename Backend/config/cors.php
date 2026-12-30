<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Cross-Origin Resource Sharing (CORS) Configuration
    |--------------------------------------------------------------------------
    |
    | The addresses whose pages a browser lets use this API. The portal's own,
    | FRONTEND_URL, is always one of them. CORS_ALLOWED_ORIGINS is for others,
    | separated by commas.
    |
    */

    'paths' => ['api/*', 'sanctum/csrf-cookie'],

    'allowed_methods' => ['*'],

    'allowed_origins' => array_values(array_unique(array_filter(array_map(
        fn (string $url) => rtrim(trim($url), '/'),
        explode(',', env('FRONTEND_URL').','.env('CORS_ALLOWED_ORIGINS', 'http://localhost:3000,http://localhost:8080'))
    )))),

    'allowed_origins_patterns' => [],

    'allowed_headers' => ['*'],

    'exposed_headers' => [],

    'max_age' => 0,

    'supports_credentials' => false,

];
