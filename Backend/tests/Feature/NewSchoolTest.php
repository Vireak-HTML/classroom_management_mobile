<?php

namespace Tests\Feature;

use App\Models\Branch;
use App\Models\RolePermission;
use App\Models\SchoolSetting;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/** What a new school starts with: defaults and one Director, but no made-up school data. */
class NewSchoolTest extends TestCase
{
    use RefreshDatabase;

    private const PASSWORD = 'Password (at least 8 characters)';

    private const AGAIN = 'The same password again';

    public function test_the_migrations_leave_defaults_but_no_school_data(): void
    {
        $this->assertSame(13, RolePermission::count());
        $this->assertSame(['grade_levels', 'grading_scale', 'security'], SchoolSetting::orderBy('key')->pluck('key')->all());
        $this->assertSame([0, 0], [User::count(), Branch::count()]);
    }

    public function test_the_defaults_do_not_overwrite_what_the_school_changed(): void
    {
        SchoolSetting::where('key', 'security')->update(['value' => ['auto_sign_out_minutes' => 5]]);
        RolePermission::where('permission_key', 'view_finance')->update(['branch_manager_allowed' => false]);
        RolePermission::where('permission_key', 'export_reports')->delete();

        (require database_path('migrations/2026_12_24_000001_add_school_defaults.php'))->up();

        $this->assertSame(5, SchoolSetting::autoSignOutMinutes());
        $this->assertFalse(RolePermission::where('permission_key', 'view_finance')->sole()->branch_manager_allowed);
        $this->assertDatabaseHas('role_permissions', ['permission_key' => 'export_reports']);
    }

    public function test_the_first_director_is_created_from_the_command_line(): void
    {
        $this->artisan('school:create-director', ['email' => ' Head@Example.com '])
            ->expectsQuestion('Full name', 'Sok Dara')
            ->expectsQuestion(self::PASSWORD, 'a-long-password')
            ->expectsQuestion(self::AGAIN, 'a-long-password')
            ->assertSuccessful();

        $director = User::sole();
        $this->assertSame(['Sok Dara', 'head@example.com', 'school_director'], [$director->name, $director->email, $director->role]);
        $this->assertTrue(Hash::check('a-long-password', $director->password));
    }

    public static function badAnswers(): array
    {
        return [
            'not an email' => ['head', 'Sok Dara', 'a-long-password', 'a-long-password'],
            'email in use' => ['Student@example.com', 'Sok Dara', 'a-long-password', 'a-long-password'],
            'no name' => ['head@example.com', '', 'a-long-password', 'a-long-password'],
            'short password' => ['head@example.com', 'Sok Dara', 'short', 'short'],
            'different passwords' => ['head@example.com', 'Sok Dara', 'a-long-password', 'another-password'],
        ];
    }

    #[DataProvider('badAnswers')]
    public function test_a_wrong_answer_creates_nobody(string $email, string $name, string $password, string $again): void
    {
        User::factory()->create(['role' => 'student', 'email' => 'student@example.com']);

        $this->artisan('school:create-director', ['email' => $email])
            ->expectsQuestion('Full name', $name)
            ->expectsQuestion(self::PASSWORD, $password)
            ->expectsQuestion(self::AGAIN, $again)
            ->assertFailed();

        $this->assertSame(1, User::count());
    }
}
