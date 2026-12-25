<?php

namespace Tests\Feature;

use App\Models\Branch;
use App\Models\User;
use App\Services\TwoStep;
use Illuminate\Encryption\Encrypter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class TwoStepTest extends TestCase
{
    use RefreshDatabase;

    private User $director;

    private User $manager;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-11-11 09:00:00');
        $branch = Branch::create(['name' => 'Kampot', 'city' => 'Kampot', 'address' => 'Street 1']);
        $this->director = User::factory()->create(['role' => 'school_director']);
        $this->manager = User::factory()->create(['role' => 'branch_manager', 'branch_id' => $branch->id]);
    }

    /** Always from the same browser: a sign-in on another device would end the sessions before it. */
    private function signIn(User $user): TestResponse
    {
        return $this->postJson('/api/v1/auth/login', ['email' => $user->email, 'password' => 'password', 'device_id' => 'browser']);
    }

    /** Each request signs in by its own token, as the portal does. */
    private function with(string $token): static
    {
        $this->app['auth']->forgetGuards();

        return $this->withToken($token);
    }

    /** The code the authenticator app shows now. Later codes come from moving the clock. */
    private function appCode(User $user): string
    {
        return TwoStep::codeAt($user->fresh()->two_factor_secret, intdiv(now()->timestamp, 30));
    }

    private function wrongCode(User $user): string
    {
        return str_pad((string) (((int) $this->appCode($user) + 500_000) % 1_000_000), 6, '0', STR_PAD_LEFT);
    }

    /** Turns it on through the API. Returns the backup codes. */
    private function setUpFor(User $user): array
    {
        $token = $this->signIn($user)->json('token');
        $this->with($token)->postJson('/api/v1/account/two-factor', ['password' => 'password'])->assertOk();
        $codes = $this->with($token)->postJson('/api/v1/account/two-factor/confirm', ['code' => $this->appCode($user)])->assertOk()->json('backup_codes');
        $this->flushHeaders();
        $this->travel(1)->minutes(); // the code used for the setup can't be used again

        return $codes;
    }

    public function test_codes_match_the_published_test_values(): void
    {
        // RFC 6238 appendix B, shortened to 6 digits. The key is "12345678901234567890".
        foreach ([59 => '287082', 1111111109 => '081804', 1111111111 => '050471', 1234567890 => '005924', 2000000000 => '279037', 20000000000 => '353130'] as $time => $code) {
            $this->assertSame($code, TwoStep::codeAt('GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ', intdiv($time, 30)));
        }
    }

    public function test_signing_in_needs_a_code_once_it_is_on(): void
    {
        $this->signIn($this->director)->assertJsonStructure(['token'])->assertJsonPath('user.two_factor_setup_required', false);
        $codes = $this->setUpFor($this->director);
        $this->assertCount(8, array_unique($codes));

        $answer = $this->signIn($this->director)->assertOk()->assertJsonPath('two_factor_required', true)->assertJsonMissing(['token'])->assertJsonMissingPath('user');
        $challenge = $answer->json('challenge');
        $this->postJson('/api/v1/auth/two-factor', ['challenge' => $challenge, 'code' => $this->wrongCode($this->director)])->assertStatus(422);

        $code = $this->appCode($this->director);
        $token = $this->postJson('/api/v1/auth/two-factor', ['challenge' => $challenge, 'code' => substr($code, 0, 3).' '.substr($code, 3)])
            ->assertOk()->assertJsonPath('user.two_factor_enabled', true)->assertJsonMissingPath('user.two_factor_secret')->json('token');
        $this->with($token)->getJson('/api/v1/auth/me')->assertOk();
        $this->flushHeaders();

        // Neither the challenge nor the code works a second time.
        $this->postJson('/api/v1/auth/two-factor', ['challenge' => $challenge, 'code' => $codes[0]])->assertUnauthorized();
        $this->postJson('/api/v1/auth/two-factor', ['challenge' => $this->signIn($this->director)->json('challenge'), 'code' => $code])->assertStatus(422);
    }

    public function test_the_other_device_stays_signed_in_until_the_code_is_right(): void
    {
        $this->setUpFor($this->director);
        $old = $this->director->createToken('old laptop')->plainTextToken;
        $challenge = $this->signIn($this->director)->json('challenge');
        $body = ['challenge' => $challenge, 'device_id' => 'browser'];
        $this->postJson('/api/v1/auth/two-factor', [...$body, 'code' => $this->wrongCode($this->director)])->assertStatus(422);
        $this->with($old)->getJson('/api/v1/auth/me')->assertOk(); // knowing the password is not enough to sign someone out

        $this->flushHeaders();
        $new = $this->postJson('/api/v1/auth/two-factor', [...$body, 'code' => $this->appCode($this->director)])->assertOk()->json('token');
        $this->with($old)->getJson('/api/v1/auth/me')->assertUnauthorized()->assertJsonPath('signed_in_elsewhere', true);
        $this->with($new)->getJson('/api/v1/auth/me')->assertOk();
    }

    public function test_a_backup_code_works_once(): void
    {
        $codes = $this->setUpFor($this->director);
        $stored = DB::table('users')->find($this->director->id);
        $this->assertStringNotContainsString(str_replace('-', '', $codes[0]), $stored->two_factor_recovery_codes);
        $this->assertStringNotContainsString($this->director->fresh()->two_factor_secret, $stored->two_factor_secret);

        $try = fn (string $code) => $this->postJson('/api/v1/auth/two-factor', ['challenge' => $this->signIn($this->director)->json('challenge'), 'code' => $code]);
        $try(strtoupper($codes[0]))->assertOk();
        $try($codes[0])->assertStatus(422);
        $try($codes[1])->assertOk();
        $this->assertCount(6, $this->director->fresh()->two_factor_recovery_codes);
    }

    public function test_guessing_is_stopped_even_with_new_sign_ins(): void
    {
        $this->setUpFor($this->director);
        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/v1/auth/two-factor', ['challenge' => $this->signIn($this->director)->json('challenge'), 'code' => $this->wrongCode($this->director)])->assertStatus(422);
        }
        $challenge = $this->signIn($this->director)->json('challenge');
        $this->postJson('/api/v1/auth/two-factor', ['challenge' => $challenge, 'code' => $this->appCode($this->director)])->assertTooManyRequests();

        $this->travel(16)->minutes();
        $this->postJson('/api/v1/auth/two-factor', ['challenge' => $challenge, 'code' => $this->appCode($this->director)])->assertUnauthorized(); // took too long
        $this->postJson('/api/v1/auth/two-factor', ['challenge' => $this->signIn($this->director)->json('challenge'), 'code' => $this->appCode($this->director)])->assertOk();
    }

    public function test_setup_needs_the_password_and_signs_out_other_devices(): void
    {
        $other = $this->signIn($this->director)->json('token');
        $token = $this->signIn($this->director)->json('token');
        $this->with($token)->postJson('/api/v1/account/two-factor', ['password' => 'wrong'])->assertStatus(422);
        $url = $this->postJson('/api/v1/account/two-factor', ['password' => 'password'])->assertOk()->json('url');
        $this->assertStringStartsWith('otpauth://totp/ClassMaster:', $url);

        // A setup that was not finished changes nothing.
        $this->postJson('/api/v1/account/two-factor/confirm', ['code' => $this->wrongCode($this->director)])->assertStatus(422);
        $this->signIn($this->director)->assertJsonStructure(['token']);

        $this->with($token)->postJson('/api/v1/account/two-factor/confirm', ['code' => $this->appCode($this->director)])->assertOk();
        $this->with($token)->getJson('/api/v1/auth/me')->assertOk();
        $this->with($other)->getJson('/api/v1/auth/me')->assertUnauthorized();
        // Someone at an unlocked computer can't replace the phone.
        $this->with($token)->postJson('/api/v1/account/two-factor', ['password' => 'password'])->assertStatus(422);
    }

    public function test_new_backup_codes_and_turning_it_off_need_a_code(): void
    {
        $old = $this->setUpFor($this->director);
        $as = fn () => $this->actingAs($this->director->fresh(), 'sanctum');
        $as()->postJson('/api/v1/account/two-factor/turn-off', ['code' => $this->wrongCode($this->director)])->assertStatus(422);
        $new = $as()->postJson('/api/v1/account/two-factor/backup-codes', ['code' => $this->appCode($this->director)])->assertOk()->json('backup_codes');
        $as()->postJson('/api/v1/account/two-factor/turn-off', ['code' => $old[0]])->assertStatus(422);
        $as()->postJson('/api/v1/account/two-factor/turn-off', ['code' => $new[0]])->assertOk();
        $this->assertNull($this->director->fresh()->two_factor_secret);
        $this->signIn($this->director)->assertJsonStructure(['token']);
    }

    public function test_a_manager_can_do_nothing_else_until_the_required_setup_is_done(): void
    {
        $token = $this->signIn($this->manager)->assertJsonPath('user.two_factor_setup_required', true)->json('token');
        $this->with($token)->getJson('/api/v1/branches')->assertForbidden()->assertJsonPath('two_factor_setup_required', true);
        $this->getJson('/api/v1/auth/me')->assertOk();
        $this->flushHeaders();

        $this->setUpFor($this->manager);
        $as = fn () => $this->actingAs($this->manager->fresh(), 'sanctum');
        $as()->getJson('/api/v1/branches')->assertOk();
        $as()->postJson('/api/v1/account/two-factor/turn-off', ['code' => $this->appCode($this->manager)])->assertForbidden();

        // It is for managers only: the Director may choose, and the mobile app is not affected.
        $this->actingAs($this->director, 'sanctum')->getJson('/api/v1/branches')->assertOk();
        $teacher = User::factory()->create(['role' => 'teacher', 'branch_id' => $this->manager->branch_id]);
        $this->actingAs($teacher, 'sanctum')->getJson('/api/v1/classes')->assertOk();
        $this->postJson('/api/v1/account/two-factor', ['password' => 'password'])->assertForbidden();
    }

    public function test_the_director_can_reset_a_manager_who_lost_the_phone(): void
    {
        $this->setUpFor($this->manager);
        $path = "/api/v1/staff/{$this->manager->id}/two-factor";
        $this->manager->createToken('old phone');
        $this->actingAs($this->manager->fresh(), 'sanctum')->deleteJson($path)->assertForbidden();
        $this->actingAs($this->director, 'sanctum')->deleteJson("/api/v1/staff/{$this->director->id}/two-factor")->assertNotFound();
        $this->deleteJson($path)->assertOk();
        $this->assertSame(0, $this->manager->tokens()->count());
        $this->signIn($this->manager)->assertJsonStructure(['token']);
    }

    public function test_a_changed_app_key_is_explained_and_can_be_repaired(): void
    {
        $this->setUpFor($this->director);
        User::encryptUsing(new Encrypter(random_bytes(32), 'AES-256-CBC'));
        try {
            $challenge = $this->signIn($this->director)->json('challenge');
            $this->postJson('/api/v1/auth/two-factor', ['challenge' => $challenge, 'code' => '123456'])
                ->assertStatus(503)->assertJsonPath('message', fn (string $message) => str_contains($message, 'APP_KEY'));

            $this->artisan('school:reset-two-step', ['email' => 'nobody@example.com'])->assertFailed();
            $this->artisan('school:reset-two-step', ['email' => strtoupper($this->director->email)])->assertSuccessful();
            $this->signIn($this->director)->assertJsonStructure(['token']);
        } finally {
            User::encryptUsing(null);
        }
    }

    public function test_the_profile_form_cannot_switch_it(): void
    {
        $this->setUpFor($this->director);
        $this->actingAs($this->director->fresh(), 'sanctum')->patchJson('/api/v1/account/profile', ['name' => 'New', 'two_factor_enabled' => false])->assertOk();
        $this->assertTrue($this->director->fresh()->two_factor_enabled);
        $this->patchJson('/api/v1/account/two-factor', ['two_factor_enabled' => false])->assertStatus(405);
    }
}
