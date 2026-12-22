<?php

namespace Tests\Feature;

use Tests\TestCase;

class HealthTest extends TestCase
{
    public function test_the_health_check_answers(): void
    {
        $this->getJson('/api/health')->assertOk()->assertJsonPath('status', 'ok');
    }

    public function test_the_front_page_goes_to_the_portal(): void
    {
        $this->get('/')->assertRedirect(config('app.frontend_url'));
    }

    public function test_unknown_and_protected_addresses_answer_in_json(): void
    {
        $this->getJson('/api/v1/nothing-here')->assertNotFound()->assertJsonStructure(['message']);
        // Also without the header that asks for JSON, as a browser would.
        $this->get('/api/v1/classes')->assertUnauthorized();
    }
}
