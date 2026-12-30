<?php

namespace Tests;

use Illuminate\Foundation\Testing\TestCase as BaseTestCase;
use Illuminate\Support\Facades\Storage;

abstract class TestCase extends BaseTestCase
{
    /** Deleting a student deletes their files, and the real folder has the files of whoever develops here. */
    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('public');
    }
}
