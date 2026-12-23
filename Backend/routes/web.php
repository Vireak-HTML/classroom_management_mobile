<?php

use Illuminate\Support\Facades\Route;

// This server only has the API. Someone who opens its address wants the portal.
Route::get('/', fn () => redirect(config('app.frontend_url')));
