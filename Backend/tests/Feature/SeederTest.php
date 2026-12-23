<?php

namespace Tests\Feature;

use App\Models\Branch;
use App\Models\User;
use Database\Seeders\ClassMasterSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use Tests\TestCase;

class SeederTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        unset($_SERVER['SEED_DIRECTOR_EMAIL'], $_SERVER['SEED_DEFAULT_PASSWORD']);
        parent::tearDown();
    }

    /** env() reads $_SERVER first, so this wins over phpunit.xml. */
    private function seedWith(string $email, string $password): void
    {
        $_SERVER['SEED_DIRECTOR_EMAIL'] = $email;
        $_SERVER['SEED_DEFAULT_PASSWORD'] = $password;
        $this->seed(ClassMasterSeeder::class);
    }

    public function test_it_creates_only_the_director_from_the_settings(): void
    {
        $this->seedWith(' Head@Example.com ', 'a-long-password');

        $director = User::sole();
        $this->assertSame(['head@example.com', 'school_director'], [$director->email, $director->role]);
        $this->assertTrue(Hash::check('a-long-password', $director->password));
        $this->assertSame('Phnom Penh Central', Branch::sole()->name);
    }

    public function test_a_second_run_does_not_add_another_director(): void
    {
        $this->seedWith('head@example.com', 'a-long-password');
        User::sole()->update(['email' => 'new@example.com']);

        $this->seedWith('', '');

        $this->assertSame('new@example.com', User::sole()->email);
        $this->assertSame('Phnom Penh Central', Branch::sole()->name);
    }

    public static function badSettings(): array
    {
        return [
            'no email' => ['', 'a-long-password', 'SEED_DIRECTOR_EMAIL must be'],
            'not an email' => ['head', 'a-long-password', 'SEED_DIRECTOR_EMAIL must be'],
            'no password' => ['head@example.com', '', 'SEED_DEFAULT_PASSWORD must have'],
            'short password' => ['head@example.com', 'short', 'SEED_DEFAULT_PASSWORD must have'],
            'email in use' => ['student@example.com', 'a-long-password', 'already belongs'],
        ];
    }

    #[DataProvider('badSettings')]
    public function test_it_saves_nothing_when_a_setting_is_wrong(string $email, string $password, string $message): void
    {
        User::factory()->create(['role' => 'student', 'email' => 'student@example.com']);

        try {
            $this->seedWith($email, $password);
            $this->fail('The seeder should have stopped.');
        } catch (RuntimeException $e) {
            $this->assertStringContainsString($message, $e->getMessage());
        }

        $this->assertSame([1, 0], [User::count(), Branch::count()]);
    }
}
