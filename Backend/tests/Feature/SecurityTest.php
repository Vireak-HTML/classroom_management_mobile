<?php

namespace Tests\Feature;

use App\Models\Announcement;
use App\Models\AppNotification;
use App\Models\Approval;
use App\Models\Assignment;
use App\Models\AttendanceRecord;
use App\Models\Branch;
use App\Models\BranchPermission;
use App\Models\SchoolClass;
use App\Models\Submission;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

/** Attacks that must not work, whoever is signed in. */
class SecurityTest extends TestCase
{
    use RefreshDatabase;

    private Branch $branch;

    private Branch $otherBranch;

    private User $director;

    private User $manager;

    private User $teacher;

    private User $student;

    private SchoolClass $class;

    protected function setUp(): void
    {
        parent::setUp();
        $this->freezeSecond();
        Notification::fake();
        Mail::fake();

        $this->branch = Branch::create(['name' => 'Central', 'city' => 'Phnom Penh', 'address' => 'Street 271']);
        $this->otherBranch = Branch::create(['name' => 'Siem Reap', 'city' => 'Siem Reap', 'address' => 'Sivutha Blvd']);
        $this->director = User::factory()->create(['role' => 'school_director']);
        $this->manager = User::factory()->create(['role' => 'branch_manager', 'branch_id' => $this->branch->id, 'two_factor_enabled' => true]);
        $this->teacher = User::factory()->create(['role' => 'teacher', 'branch_id' => $this->branch->id]);
        $this->student = User::factory()->create([
            'role' => 'student', 'branch_id' => $this->branch->id, 'student_code' => '54321',
            'guardian_email' => 'parent@example.test', 'guardian_phone' => '012345678',
        ]);
        $this->class = SchoolClass::create(['teacher_id' => $this->teacher->id, 'branch_id' => $this->branch->id, 'name' => 'Biology', 'subject' => 'Biology', 'class_code' => 'ABC123'])->refresh();
        $this->class->students()->attach($this->student->id);
    }

    private function as(User $user): static
    {
        return $this->actingAs($user, 'sanctum');
    }

    private function allow(string $key, bool $allowed = true): void
    {
        BranchPermission::updateOrCreate(['branch_id' => $this->branch->id, 'permission_key' => $key], ['allowed' => $allowed]);
    }

    // ── Taking over an account ───────────────────────────────────────────────

    public function test_changing_the_sign_in_email_needs_the_password(): void
    {
        // Someone holding an unlocked phone could otherwise move the account to their own address and reset the password.
        $this->as($this->student)->patchJson('/api/v1/account/profile', ['email' => 'thief@example.test'])->assertStatus(422)->assertJsonValidationErrors('current_password');
        $this->patchJson('/api/v1/account/profile', ['email' => 'thief@example.test', 'current_password' => 'wrong'])->assertStatus(422);
        $this->assertNotSame('thief@example.test', $this->student->fresh()->email);

        $this->patchJson('/api/v1/account/profile', ['name' => 'New Name', 'email' => $this->student->email])->assertOk(); // unchanged
        $this->patchJson('/api/v1/account/profile', ['email' => 'Mine@example.test', 'current_password' => 'password'])->assertOk()->assertJsonPath('email', 'mine@example.test');
    }

    public function test_the_current_password_cannot_be_guessed_without_limit(): void
    {
        $guess = ['current_password' => 'wrong', 'password' => 'river stone 42', 'password_confirmation' => 'river stone 42'];
        $this->as($this->student);
        foreach (range(1, 10) as $i) {
            $this->postJson('/api/v1/account/password', $guess)->assertStatus(422);
        }
        $this->postJson('/api/v1/account/password', $guess)->assertStatus(429);
        // The other form that checks the password shares the limit.
        $this->patchJson('/api/v1/account/profile', ['email' => 'x@example.test', 'current_password' => 'wrong'])->assertStatus(429);
        $this->patchJson('/api/v1/account/profile', ['phone' => '012'])->assertOk();
    }

    public function test_the_school_can_give_someone_a_new_password(): void
    {
        $this->student->createToken('phone');
        $path = "/api/v1/students/{$this->student->id}/password";
        $new = ['password' => 'river stone 42', 'current_password' => 'password'];
        $this->as($this->manager)->postJson($path, ['password' => 'river stone 42'])->assertStatus(422)->assertJsonValidationErrors('current_password');
        $this->postJson($path, [...$new, 'current_password' => 'wrong'])->assertStatus(422)->assertJsonValidationErrors('current_password');
        $this->postJson($path, [...$new, 'password' => '12345678'])->assertStatus(422)->assertJsonValidationErrors('password');
        $this->postJson($path, [...$new, 'password' => "{$this->student->student_code}abc"])->assertStatus(422); // about the student, not the manager
        $this->assertSame(1, $this->student->tokens()->count());

        $this->postJson($path, $new)->assertOk()->assertJsonPath('sign_in', $this->student->email);
        $this->assertSame(0, $this->student->tokens()->count());
        $this->assertDatabaseHas('app_notifications', ['user_id' => $this->student->id, 'type' => 'security']);
        $signIn = fn (string $password) => $this->postJson('/api/v1/auth/login', ['email' => $this->student->email, 'password' => $password]);
        $signIn('password')->assertUnauthorized();
        $signIn('river stone 42')->assertOk();
    }

    public function test_nobody_sets_a_password_above_them_or_outside_their_branch(): void
    {
        $new = ['password' => 'river stone 42', 'current_password' => 'password'];
        $set = fn (User $by, string $path) => $this->as($by)->postJson("/api/v1/$path/password", $new);
        $colleague = User::factory()->create(['role' => 'branch_manager', 'branch_id' => $this->branch->id, 'two_factor_enabled' => true]);
        $elsewhere = User::factory()->create(['role' => 'student', 'branch_id' => $this->otherBranch->id]);

        $set($this->manager, "staff/{$colleague->id}")->assertForbidden();
        $set($this->manager, "staff/{$this->director->id}")->assertNotFound();
        $set($this->manager, "staff/{$this->manager->id}")->assertStatus(422);
        $set($this->manager, "students/{$elsewhere->id}")->assertForbidden();
        $set($this->manager, "students/{$this->teacher->id}")->assertNotFound();
        $set($this->teacher, "students/{$this->student->id}")->assertForbidden();
        $set($this->director, "staff/{$this->director->id}")->assertNotFound();
        $set($this->manager, "staff/{$this->teacher->id}")->assertOk();
        $this->allow('manage_teachers_staff', false);
        $set($this->manager, "staff/{$this->teacher->id}")->assertForbidden();

        // The Director can, and the second step still guards the manager's account.
        $set($this->director, "staff/{$colleague->id}")->assertOk();
        $this->postJson('/api/v1/auth/login', ['email' => $colleague->email, 'password' => 'river stone 42'])->assertOk()->assertJsonPath('two_factor_required', true);
    }

    public function test_slow_guessing_at_the_sign_in_is_stopped(): void
    {
        $limited = false;
        foreach (range(1, 60) as $i) {
            $limited = $limited || $this->postJson('/api/v1/auth/login', ['email' => '54321', 'password' => "guess-$i"])->status() === 429;
            $this->travel(20)->seconds(); // stays below the limit per minute
        }
        $this->assertTrue($limited);
    }

    public function test_passwords_that_are_easy_to_guess_are_refused(): void
    {
        $signUp = fn (string $password) => $this->postJson('/api/v1/auth/register', ['name' => 'Sok Dara', 'email' => 'sokdara2010@example.test', 'password' => $password, 'password_confirmation' => $password]);
        foreach (['12345678', 'Password1', 'qwertyuiop', 'aaaaaaaa', 'sokdara2010', 'classmaster'] as $password) {
            $signUp($password)->assertStatus(422)->assertJsonValidationErrors('password');
        }
        $signUp('river stone 42')->assertCreated();

        $student = ['first_name' => 'A', 'last_name' => 'B', 'grade_level' => 'Grade 7', 'branch_id' => $this->branch->id];
        $this->as($this->manager)->postJson('/api/v1/students', [...$student, 'password' => '12345678'])->assertStatus(422);
        $this->postJson('/api/v1/students', [...$student, 'password' => 'river stone 42'])->assertCreated();
    }

    public function test_the_addresses_of_students_without_email_cannot_be_claimed(): void
    {
        $address = '99999'.User::PLACEHOLDER_DOMAIN;
        $this->postJson('/api/v1/auth/register', ['name' => 'X', 'email' => $address, 'password' => 'river stone 42', 'password_confirmation' => 'river stone 42'])->assertStatus(422);
        $this->as($this->student)->patchJson('/api/v1/account/profile', ['email' => $address, 'current_password' => 'password'])->assertStatus(422);
    }

    // ── Seeing too much ──────────────────────────────────────────────────────

    public function test_teachers_and_students_never_get_contact_details_of_others(): void
    {
        $assignment = Assignment::create(['school_class_id' => $this->class->id, 'created_by' => $this->teacher->id, 'title' => 'Essay', 'points' => 10, 'status' => 'published']);
        $late = User::factory()->create(['role' => 'student', 'branch_id' => $this->branch->id, 'guardian_phone' => '012345678', 'guardian_email' => 'parent@example.test']);
        $this->class->students()->attach($late->id);
        Submission::create(['assignment_id' => $assignment->id, 'student_id' => $this->student->id, 'status' => 'turned_in', 'submitted_at' => now()]);
        AttendanceRecord::create(['school_class_id' => $this->class->id, 'student_id' => $this->student->id, 'attendance_date' => today(), 'status' => 'present', 'marked_by' => $this->teacher->id]);

        $class = "/api/v1/classes/{$this->class->id}";
        foreach ([$class, '/api/v1/classes', "$class/students", "$class/students/{$this->student->id}", "$class/attendance?date=".today()->toDateString(), "/api/v1/assignments/{$assignment->id}/submissions"] as $url) {
            $json = $this->as($this->teacher)->getJson($url)->assertOk()->getContent();
            foreach (['guardian_', 'notification_preferences', 'two_factor_enabled', '012345678'] as $private) {
                $this->assertStringNotContainsString($private, $json, "$url shows $private");
            }
        }
        $this->assertStringNotContainsString('guardian_', $this->postJson("$class/students", ['student_ids' => [$late->id]])->assertOk()->getContent());

        foreach ([$class, '/api/v1/classes', "$class/overview", '/api/v1/assignments', "/api/v1/assignments/{$assignment->id}"] as $url) {
            $this->assertStringNotContainsString('ABC123', $this->as($this->student)->getJson($url)->assertOk()->getContent(), "$url shows the join code");
        }
        $this->assertStringContainsString('ABC123', $this->as($this->teacher)->getJson($class)->getContent());
    }

    public function test_other_staff_only_see_announcements_that_were_sent_to_them(): void
    {
        $staff = User::factory()->create(['role' => 'staff', 'branch_id' => $this->branch->id]);
        $make = fn (string $audience, string $status) => Announcement::create(['created_by' => $this->director->id, 'audience' => $audience, 'title' => "$audience $status", 'message' => 'x', 'status' => $status, 'scheduled_at' => now()->addDay()]);
        [$sent, $draft, $teachers] = [$make('all_branches', 'sent'), $make('all_branches', 'scheduled'), $make('teachers', 'sent')];

        $this->as($staff)->getJson('/api/v1/announcements')->assertOk()->assertJsonCount(1)->assertJsonPath('0.id', $sent->id);
        $this->getJson("/api/v1/announcements/{$draft->id}")->assertForbidden();
        $this->getJson("/api/v1/announcements/{$teachers->id}")->assertForbidden();
    }

    // ── Getting more rights ──────────────────────────────────────────────────

    public function test_a_manager_cannot_give_themselves_more_permissions(): void
    {
        $url = "/api/v1/branches/{$this->branch->id}/permissions";
        $this->allow('manage_roles_permissions');
        $this->allow('view_finance', false);
        $set = fn (string $key, bool $allowed) => ['permissions' => [['permission_key' => $key, 'allowed' => $allowed]]];

        $this->as($this->manager)->putJson($url, $set('edit_fee_structure', true))->assertForbidden();
        $this->putJson($url, $set('approve_reject_requests', true))->assertForbidden();
        $this->deleteJson($url)->assertForbidden(); // would bring finance back
        $this->assertDatabaseMissing('branch_permissions', ['permission_key' => 'edit_fee_structure']);

        $this->putJson($url, $set('send_announcements', false))->assertOk(); // giving something up is fine
        $this->as($this->director)->putJson($url, $set('edit_fee_structure', true))->assertOk();
        $this->deleteJson($url)->assertOk();
    }

    public function test_a_manager_cannot_change_their_own_role(): void
    {
        $this->as($this->manager)->patchJson("/api/v1/staff/{$this->manager->id}", ['role' => 'teacher'])->assertForbidden();
        $this->patchJson("/api/v1/staff/{$this->manager->id}", ['name' => 'New Name', 'role' => 'branch_manager'])->assertOk();
    }

    public function test_teachers_cannot_pull_students_of_another_branch_into_a_class(): void
    {
        $far = User::factory()->create(['role' => 'student', 'branch_id' => $this->otherBranch->id, 'email' => 'far@example.test', 'name' => 'Far Away']);
        $response = $this->as($this->teacher)->postJson("/api/v1/classes/{$this->class->id}/invites", ['emails' => ['far@example.test']])->assertOk()
            ->assertJsonPath('enrolled', [])->assertJsonPath('skipped', ['far@example.test']);
        $this->assertStringNotContainsString('Far Away', $response->getContent());
        $this->assertFalse($this->class->students()->whereKey($far->id)->exists());
    }

    public function test_one_approved_hire_allows_exactly_one_person(): void
    {
        $approval = Approval::create(['branch_id' => $this->branch->id, 'requested_by' => $this->manager->id, 'type' => 'hire', 'title' => 'Teacher', 'status' => 'approved']);
        $stale = Approval::openFor('hire', $approval->id, $this->branch->id);
        $this->assertTrue(Approval::find($approval->id)->use());
        $this->assertFalse($stale->use()); // read before the other request used it
    }

    // ── Flooding and bad input ───────────────────────────────────────────────

    public function test_help_requests_messages_and_uploads_cannot_flood_the_school(): void
    {
        $ticket = ['topic' => 'Other', 'subject' => 'Hi', 'message' => 'Hello'];
        $this->as($this->student);
        foreach (range(1, 5) as $i) {
            $this->postJson('/api/v1/support/tickets', $ticket)->assertCreated();
        }
        $this->postJson('/api/v1/support/tickets', $ticket)->assertStatus(429)->assertJsonPath('message', 'Too many tries. Try again in 1 hour.');
        $this->postJson('/api/v1/conversations', ['recipient_id' => $this->teacher->id, 'body' => str_repeat('a', 5001)])->assertStatus(422);

        $statuses = collect(range(1, 35))->map(fn () => $this->postJson('/api/v1/conversations', ['recipient_id' => $this->teacher->id, 'body' => 'Hi'])->status());
        $this->assertContains(429, $statuses);
    }

    public function test_every_signed_in_request_is_limited(): void
    {
        $this->as($this->student);
        $this->assertNotNull($this->getJson('/api/v1/notifications')->assertOk()->headers->get('X-RateLimit-Limit'));
    }

    public function test_nonsense_input_is_refused_and_never_a_server_error(): void
    {
        foreach ([
            ['post', '/api/v1/auth/login', ['email' => ['a'], 'password' => 'x']],
            ['post', '/api/v1/auth/forgot-password', ['email' => ['a']]],
            ['post', '/api/v1/auth/register', ['name' => 'A', 'email' => 'a@example.test', 'password' => 'river stone 42', 'password_confirmation' => 'river stone 42', 'device_id' => ['x']]],
            ['post', '/api/v1/auth/register', ['name' => 'A', 'email' => 'a@example.test', 'password' => 'river stone 42', 'password_confirmation' => 'river stone 42', 'device_id' => str_repeat('x', 65)]],
        ] as [$method, $url, $body]) {
            $this->json($method, $url, $body)->assertStatus(422);
        }

        $this->as($this->teacher)->getJson("/api/v1/classes/{$this->class->id}/attendance?date=yesterday'--")->assertStatus(422);
        $this->getJson('/api/v1/contacts?q[]=a')->assertStatus(422);
        $this->getJson('/api/v1/support/help-articles?q[]=a')->assertStatus(422);
        $this->getJson('/api/v1/assignments?school_class_id=abc')->assertStatus(422);
        $this->getJson('/api/v1/classes/abc')->assertNotFound();
        $this->as($this->director)->getJson('/api/v1/director/search?q[]=a')->assertStatus(422);
        $this->getJson('/api/v1/students?branch_id=abc')->assertStatus(422);
        $this->getJson('/api/v1/staff?branch_id[]=1')->assertStatus(422);
        $this->getJson('/api/v1/finance/summary?branch_id=abc')->assertStatus(422);
        $this->getJson('/api/v1/director/dashboard?branch_id=abc')->assertStatus(422);
        $this->getJson('/api/v1/approvals?status[]=x')->assertStatus(422);
        $this->putJson('/api/v1/settings/school', ['security' => ['auto_sign_out_minutes' => 'never']])->assertStatus(422);
        $this->patchJson('/api/v1/account/preferences', ['notification_preferences' => ['daily_summary' => ['a' => str_repeat('x', 10)]]])->assertStatus(422);
    }

    public function test_pictures_come_from_the_upload_and_old_ones_are_deleted(): void
    {
        Storage::fake('public');
        // A picture on someone else's server would tell its owner who looks at it, and when.
        $this->as($this->student)->patchJson('/api/v1/account/profile', ['avatar_url' => 'https://tracker.example/x.png'])->assertOk();
        $this->assertNull($this->student->fresh()->avatar_url);

        $png = fn () => UploadedFile::fake()->createWithContent('me.png', base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));
        $this->post('/api/v1/account/avatar', ['photo' => $png()], ['Accept' => 'application/json'])->assertOk();
        $this->post('/api/v1/account/avatar', ['photo' => $png()], ['Accept' => 'application/json'])->assertOk();
        $this->assertCount(1, Storage::disk('public')->allFiles("avatars/{$this->student->id}"));
        $this->deleteJson('/api/v1/account/avatar')->assertOk();
        $this->assertCount(0, Storage::disk('public')->allFiles("avatars/{$this->student->id}"));
    }

    public function test_answers_carry_the_security_headers(): void
    {
        $this->getJson('/api/health')->assertOk()
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeader('Referrer-Policy', 'no-referrer');
    }

    public function test_notifications_stay_manageable(): void
    {
        AppNotification::insert(array_map(fn ($i) => ['user_id' => $this->student->id, 'type' => 'x', 'title' => "N$i", 'body' => 'x', 'created_at' => now(), 'updated_at' => now()], range(1, 250)));
        $this->assertLessThanOrEqual(200, count($this->as($this->student)->getJson('/api/v1/notifications')->assertOk()->json()));
    }
}
