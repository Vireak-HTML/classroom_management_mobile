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

    /** Without this answer a browser blocks the portal, which then says that it can't reach the server. */
    public function test_a_browser_lets_the_portal_in_without_a_second_setting(): void
    {
        $before = $_SERVER;
        try {
            unset($_SERVER['CORS_ALLOWED_ORIGINS']);
            $_SERVER['FRONTEND_URL'] = 'https://portal.example/';
            $this->refreshApplication();
        } finally {
            $_SERVER = $before;
        }

        $this->withHeader('Origin', 'https://portal.example')->getJson('/api/health')
            ->assertOk()->assertHeader('Access-Control-Allow-Origin', 'https://portal.example');
        $this->withHeaders(['Origin' => 'https://portal.example', 'Access-Control-Request-Method' => 'POST'])
            ->options('/api/v1/auth/login')
            ->assertNoContent()->assertHeader('Access-Control-Allow-Origin', 'https://portal.example');
        $this->withHeader('Origin', 'https://elsewhere.example')->getJson('/api/health')
            ->assertHeaderMissing('Access-Control-Allow-Origin');
    }

    public function test_unknown_and_protected_addresses_answer_in_json(): void
    {
        $this->getJson('/api/v1/nothing-here')->assertNotFound()->assertJsonStructure(['message']);
        // Also without the header that asks for JSON, as a browser would.
        $this->get('/api/v1/classes')->assertUnauthorized();
    }
}
