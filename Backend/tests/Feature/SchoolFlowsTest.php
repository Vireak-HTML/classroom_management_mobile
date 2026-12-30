<?php

namespace Tests\Feature;

use App\Models\AcademicYear;
use App\Models\Announcement;
use App\Models\AppNotification;
use App\Models\Approval;
use App\Models\Assignment;
use App\Models\AttendanceRecord;
use App\Models\Branch;
use App\Models\BranchPermission;
use App\Models\FeeInvoice;
use App\Models\Report;
use App\Models\ReportSchedule;
use App\Models\RolePermission;
use App\Models\SchoolClass;
use App\Models\Submission;
use App\Models\User;
use App\Notifications\AccountInvite;
use App\Notifications\PortalEmail;
use App\Services\BranchPermissions;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Notifications\AnonymousNotifiable;
use Illuminate\Support\Facades\Notification;
use RuntimeException;
use Tests\TestCase;

/** How people, requests, permissions and scheduled work move through the school. */
class SchoolFlowsTest extends TestCase
{
    use RefreshDatabase;

    private User $director;

    private User $manager;

    private User $teacher;

    private Branch $branch;

    private Branch $otherBranch;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-11-11 03:00:00'); // Wednesday, 10:00 at the school
        Notification::fake();

        $this->director = User::factory()->create(['role' => 'school_director']);
        $this->branch = Branch::create(['name' => 'Phnom Penh Central', 'city' => 'Phnom Penh', 'address' => 'Street 271']);
        AcademicYear::create(['label' => '2026 to 2027', 'is_current' => true])->terms()
            ->create(['name' => 'Term 1', 'starts_at' => '2026-09-07', 'ends_at' => '2026-12-18', 'status' => 'active']);
        $this->manager = User::factory()->create(['role' => 'branch_manager', 'branch_id' => $this->branch->id, 'two_factor_enabled' => true]); // the default settings require it
        $this->otherBranch = Branch::create(['name' => 'Siem Reap', 'city' => 'Siem Reap', 'address' => 'Sivutha Blvd']);
        $this->teacher = User::factory()->create(['role' => 'teacher', 'branch_id' => $this->branch->id]);
    }

    private function as(User $user): static
    {
        return $this->actingAs($user, 'sanctum');
    }

    private function allow(string $key, bool $allowed = true): void
    {
        BranchPermission::updateOrCreate(['branch_id' => $this->branch->id, 'permission_key' => $key], ['allowed' => $allowed]);
    }

    private function makeClass(array $attributes = []): SchoolClass
    {
        return SchoolClass::create(['teacher_id' => $this->teacher->id, 'branch_id' => $this->branch->id, 'name' => 'Biology', 'subject' => 'Biology', 'class_code' => 'ABC123', ...$attributes])->refresh();
    }

    /** Reads the token out of the link in the invite email. */
    private function inviteLink(User $user): array
    {
        $url = null;
        Notification::assertSentTo($user, AccountInvite::class, function (AccountInvite $invite) use ($user, &$url) {
            $url = $invite->toMail($user)->actionUrl;

            return true;
        });
        $this->assertStringContainsString('/#/reset-password?', $url);
        parse_str(parse_url($url, PHP_URL_FRAGMENT) ? explode('?', $url, 2)[1] : '', $query);

        return $query;
    }

    // ── Accounts ─────────────────────────────────────────────────────────────

    public function test_a_new_branch_gives_its_manager_an_account_they_can_open(): void
    {
        $branch = ['name' => 'Kampot', 'city' => 'Kampot', 'address' => 'River Rd', 'student_capacity' => 100, 'manager_email' => 'Dara.Sok@example.test', 'permission_preset' => 'Limited Access'];
        $id = $this->as($this->director)->postJson('/api/v1/branches', $branch)->assertCreated()
            ->assertJsonPath('invite_sent', true)->assertJsonPath('manager.name', 'Dara Sok')->json('id');

        $manager = User::where('email', 'dara.sok@example.test')->firstOrFail();
        $link = $this->inviteLink($manager);
        $this->travel(6)->days(); // longer than a password reset link lives
        $body = [...$link, 'password' => 'my-password', 'password_confirmation' => 'my-password'];
        $this->postJson('/api/v1/auth/reset-password', [...$body, 'invite' => false])->assertStatus(422);
        $this->postJson('/api/v1/auth/reset-password', $body)->assertOk()->assertJsonPath('role', 'branch_manager');
        $this->postJson('/api/v1/auth/reset-password', $body)->assertStatus(422); // works once

        $login = $this->postJson('/api/v1/auth/login', ['email' => 'DARA.SOK@example.test', 'password' => 'my-password'])->assertOk()
            ->assertJsonPath('user.branch_id', $id)->assertJsonPath('user.auto_sign_out_minutes', 30);
        $this->assertSame(['view_branch_dashboard' => 'edit', 'view_finance' => 'view'], $login->json('user.permissions'));

        $this->as($this->director)->postJson('/api/v1/branches', [...$branch, 'name' => 'Kep'])->assertStatus(422);
        $this->assertDatabaseMissing('branches', ['name' => 'Kep']);
    }

    public function test_new_staff_and_students_sign_in_with_the_password_the_school_gave_them(): void
    {
        $teacher = ['name' => 'Dara Sok', 'email' => 'Dara@example.test', 'branch_id' => $this->branch->id, 'role' => 'teacher'];
        $this->as($this->director)->postJson('/api/v1/staff', $teacher)->assertJsonValidationErrorFor('password');
        $this->postJson('/api/v1/staff', [...$teacher, 'password' => 'short'])->assertJsonValidationErrorFor('password');
        $this->postJson('/api/v1/staff', [...$teacher, 'password' => 'first-password'])->assertCreated()->assertJsonMissingPath('password');
        $signIn = fn (string $name, string $password) => $this->postJson('/api/v1/auth/login', ['email' => $name, 'password' => $password]);
        $signIn('dara@example.test', 'first-password')->assertOk()->assertJsonPath('user.role', 'teacher');

        $student = ['first_name' => 'Ana', 'last_name' => 'Chan', 'grade_level' => 'Grade 7', 'branch_id' => $this->branch->id];
        $this->as($this->manager)->postJson('/api/v1/students', $student)->assertJsonValidationErrorFor('password');
        // A young student without any email address.
        $code = $this->postJson('/api/v1/students', [...$student, 'password' => 'first-password'])->assertCreated()->assertJsonMissingPath('password')->json('student_code');
        $signIn($code, 'first-password')->assertOk()->assertJsonPath('user.name', 'Ana Chan');

        // They can choose their own password later.
        $ana = User::where('student_code', $code)->first();
        $this->as($ana)->postJson('/api/v1/account/password', ['current_password' => 'first-password', 'password' => 'my-own-one', 'password_confirmation' => 'my-own-one'])->assertOk();
        $signIn($code, 'first-password')->assertUnauthorized();
        $signIn($code, 'my-own-one')->assertOk();
        Notification::assertNothingSent();
    }

    public function test_a_student_can_be_invited_directly_or_through_a_guardian_until_they_sign_in(): void
    {
        $this->as($this->manager);
        $add = fn (array $extra) => User::find($this->postJson('/api/v1/students', ['first_name' => 'Ana', 'last_name' => 'Chan', 'grade_level' => 'Grade 7', 'branch_id' => $this->branch->id, 'password' => 'first-password', ...$extra])->assertCreated()->json('id'));
        $own = $add(['email' => 'ana@example.test']);
        $this->patchJson("/api/v1/students/{$own->id}", ['email' => 'ana.new@example.test'])->assertJsonPath('email', 'ana.new@example.test'); // a typing mistake
        $this->assertSame('ana.new@example.test', $own->refresh()->routeNotificationForMail());

        $young = $add([]);
        $this->postJson("/api/v1/students/{$young->id}/invite")->assertStatus(422); // no address to send it to
        $this->patchJson("/api/v1/students/{$young->id}", ['guardian_email' => 'mum@example.test'])->assertOk();
        $this->postJson("/api/v1/students/{$young->id}/invite")->assertOk();
        $this->postJson("/api/v1/students/{$young->id}/invite")->assertStatus(429);
        $this->assertSame('mum@example.test', $young->refresh()->routeNotificationForMail());
        $this->postJson('/api/v1/auth/reset-password', [...$this->inviteLink($young), 'password' => 'my-password', 'password_confirmation' => 'my-password'])->assertOk()->assertJsonPath('sign_in', $young->student_code);
        $this->postJson('/api/v1/auth/login', ['email' => $young->student_code, 'password' => 'my-password'])->assertOk()->assertJsonPath('user.id', $young->id);

        // Once they use the account, nobody else can take it over through its email address.
        $this->postJson('/api/v1/auth/login', ['email' => 'ana.new@example.test', 'password' => 'first-password'])->assertOk();
        foreach ([$own, $young] as $student) {
            $this->as($this->manager)->patchJson("/api/v1/students/{$student->id}", ['email' => 'taken-over@example.test'])->assertStatus(422);
            $this->travel(2)->minutes();
            $this->postJson("/api/v1/students/{$student->id}/invite")->assertStatus(422);
        }
    }

    public function test_a_teacher_who_has_not_signed_in_yet_can_be_invited_again(): void
    {
        $new = User::factory()->unverified()->create(['role' => 'teacher', 'branch_id' => $this->branch->id]);
        $elsewhere = User::factory()->unverified()->create(['role' => 'teacher', 'branch_id' => $this->otherBranch->id]);
        $this->as($this->manager)->postJson("/api/v1/staff/{$new->id}/invite")->assertOk();
        $this->assertArrayHasKey('token', $this->inviteLink($new));
        $this->postJson("/api/v1/staff/{$new->id}/invite")->assertStatus(429); // just sent
        $this->postJson("/api/v1/staff/{$this->teacher->id}/invite")->assertStatus(422); // already signed up
        $this->postJson("/api/v1/staff/{$elsewhere->id}/invite")->assertForbidden();
        Notification::assertNotSentTo($elsewhere, AccountInvite::class);
    }

    public function test_only_students_can_sign_up_and_joining_a_class_sets_their_branch(): void
    {
        $class = $this->makeClass();
        $body = ['name' => 'Self Made', 'email' => 'self@example.test', 'password' => 'my-password', 'password_confirmation' => 'my-password', 'role' => 'teacher', 'branch_id' => $this->branch->id];
        $this->postJson('/api/v1/auth/register', $body)->assertCreated()->assertJsonPath('user.role', 'student')->assertJsonPath('user.branch_id', null);

        $user = User::where('email', 'self@example.test')->first();
        $this->as($user)->postJson('/api/v1/classes/join', ['class_code' => $class->class_code])->assertOk();
        $this->assertSame($this->branch->id, $user->refresh()->branch_id);
    }

    public function test_an_account_is_still_created_when_the_email_fails(): void
    {
        Notification::shouldReceive('sendNow')->andThrow(new RuntimeException('mail is down'));
        $this->as($this->director)->postJson('/api/v1/branches', ['name' => 'Kampot', 'city' => 'Kampot', 'address' => 'River Rd', 'student_capacity' => 100, 'manager_email' => 'm@example.test'])
            ->assertCreated()->assertJsonPath('invite_sent', false);
        $this->assertDatabaseHas('users', ['email' => 'm@example.test', 'role' => 'branch_manager']);
    }

    public function test_sign_in_is_limited_per_account_not_per_school_network(): void
    {
        foreach (range(1, 30) as $i) {
            $this->postJson('/api/v1/auth/login', ['email' => "student$i@example.test", 'password' => 'x'])->assertUnauthorized();
        }
        foreach (range(1, 10) as $i) {
            $this->postJson('/api/v1/auth/login', ['email' => 'target@example.test', 'password' => 'x'])->assertUnauthorized();
        }
        $this->postJson('/api/v1/auth/login', ['email' => 'Target@example.test', 'password' => 'x'])->assertStatus(429);
    }

    public function test_the_portal_signs_people_out_after_a_break_but_the_mobile_app_does_not(): void
    {
        $portal = $this->manager->createToken('web')->plainTextToken;
        $mobile = $this->teacher->createToken('phone')->plainTextToken;
        $get = function (string $token) {
            $this->app['auth']->forgetGuards();

            return $this->getJson('/api/v1/auth/me', ['Authorization' => "Bearer $token"])->status();
        };
        $this->assertSame([200, 200], [$get($portal), $get($mobile)]);
        $this->travel(25)->minutes();
        $this->assertSame(200, $get($portal)); // activity restarts the clock
        $this->travel(25)->minutes();
        $this->assertSame(200, $get($portal));
        $this->travel(31)->minutes();
        $this->assertSame([401, 200], [$get($portal), $get($mobile)]);
    }

    // ── Permissions ──────────────────────────────────────────────────────────

    public function test_switching_a_permission_off_blocks_the_branch_manager(): void
    {
        $student = User::factory()->create(['role' => 'student', 'branch_id' => $this->branch->id]);
        $branch = "branches/{$this->branch->id}";
        $calls = [
            'view_branch_dashboard' => [['GET', 'director/dashboard']],
            'manage_teachers_staff' => [['GET', 'staff'], ['GET', "staff/{$this->teacher->id}"], ['GET', "$branch/teachers"], ['PATCH', "staff/{$this->teacher->id}"]],
            'manage_students_enrollment' => [['GET', 'students'], ['GET', "$branch/students"], ['PATCH', "students/{$student->id}"]],
            'view_finance' => [['GET', 'finance/summary'], ['GET', 'finance/invoices'], ['GET', 'finance/expenses'], ['GET', "$branch/finance"], ['POST', 'reports', ['report_type' => 'finance']]],
            'send_announcements' => [['POST', 'announcements', ['audience' => 'teachers', 'title' => 't', 'message' => 'm']]],
            'export_reports' => [['GET', 'reports/schedules']],
            'create_edit_branches' => [['PATCH', $branch]],
            'manage_roles_permissions' => [['PUT', "$branch/permissions", ['permissions' => [['permission_key' => 'view_finance', 'allowed' => true]]]]],
        ];
        foreach ($calls as $key => $requests) {
            foreach ([true, false] as $allowed) {
                $this->allow($key, $allowed);
                foreach ($requests as $request) {
                    [$method, $path, $body] = [...$request, []];
                    $status = $this->as($this->manager)->json($method, "/api/v1/$path", $body)->status();
                    $this->assertSame($allowed, $status < 300, "$key ".($allowed ? 'on' : 'off').": $method $path gave $status");
                }
            }
            $this->allow($key);
            foreach ($requests as $request) {
                [$method, $path, $body] = [...$request, []];
                $this->assertLessThan(300, $this->as($this->director)->json($method, "/api/v1/$path", $body)->status());
            }
        }
    }

    public function test_a_manager_adds_teachers_and_staff_to_their_own_branch_only(): void
    {
        $person = fn (string $role, ?Branch $branch = null) => ['name' => 'New Person', 'email' => uniqid().'@example.test', 'branch_id' => ($branch ?? $this->branch)->id, 'role' => $role, 'password' => 'first-password'];
        $this->as($this->manager)->getJson('/api/v1/auth/me')->assertJsonPath('permissions.hire_new_teachers', 'edit');
        $this->postJson('/api/v1/staff', $person('teacher'))->assertCreated()->assertJsonPath('branch_id', $this->branch->id);
        $this->postJson('/api/v1/staff', $person('staff'))->assertCreated();
        foreach ([$person('branch_manager'), $person('teacher', $this->otherBranch)] as $refused) {
            $this->postJson('/api/v1/staff', $refused)->assertForbidden();
            $this->assertDatabaseMissing('users', ['email' => $refused['email']]);
        }
        $this->postJson('/api/v1/staff', $person('school_director'))->assertJsonValidationErrorFor('role');

        $this->allow('hire_new_teachers', false);
        $this->postJson('/api/v1/staff', $person('teacher'))->assertForbidden();
    }

    public function test_the_branch_shows_the_new_email_of_its_manager(): void
    {
        $this->branch->update(['manager_email' => ucfirst($this->manager->email)]);
        $this->otherBranch->update(['manager_email' => 'someone@example.test']);
        $this->as($this->manager)->patchJson('/api/v1/account/profile', ['email' => 'new@example.test', 'current_password' => 'password'])->assertOk();
        $this->assertSame(['new@example.test', 'someone@example.test'], [$this->branch->fresh()->manager_email, $this->otherBranch->fresh()->manager_email]);

        $this->branch->update(['manager_email' => 'office@example.test']); // not theirs, so it stays
        $this->patchJson('/api/v1/account/profile', ['email' => 'newer@example.test', 'current_password' => 'password'])->assertOk();
        $this->assertSame('office@example.test', $this->branch->fresh()->manager_email);
    }

    public function test_managers_without_their_staff_do_not_start_to_hire(): void
    {
        $migration = require database_path('migrations/2026_12_30_000001_let_branch_managers_add_staff.php');
        $hire = fn (Branch $branch) => app(BranchPermissions::class)->effective($branch->id)->firstWhere('permission_key', 'hire_new_teachers')['allowed'];
        $role = fn (string $key, bool $allowed) => RolePermission::where('permission_key', $key)->update(['branch_manager_allowed' => $allowed, 'branch_manager_scope' => $allowed ? 'own_branch' : 'none']);

        $role('hire_new_teachers', false);
        $this->allow('manage_teachers_staff', false);
        $migration->up();
        $this->assertSame([false, true], [$hire($this->branch), $hire($this->otherBranch)]);

        $role('hire_new_teachers', false);
        $role('manage_teachers_staff', false);
        $migration->up();
        $this->assertFalse($hire($this->otherBranch));
    }

    public function test_view_only_finance_and_school_wide_dashboard(): void
    {
        $student = User::factory()->create(['role' => 'student', 'branch_id' => $this->branch->id]);
        $invoice = ['branch_id' => $this->branch->id, 'student_id' => $student->id, 'title' => 'Term 1', 'amount' => 50, 'due_date' => '2026-12-01'];
        $this->as($this->manager)->getJson('/api/v1/finance/summary')->assertOk();
        $expense = ['branch_id' => $this->branch->id, 'category' => 'Rent', 'amount' => 20, 'incurred_on' => '2026-01-05'];
        $this->postJson('/api/v1/finance/invoices', $invoice)->assertForbidden();
        $this->postJson('/api/v1/finance/expenses', $expense)->assertForbidden();
        $this->allow('edit_fee_structure');
        $this->postJson('/api/v1/finance/invoices', $invoice)->assertCreated();
        $this->postJson('/api/v1/finance/invoices', [...$invoice, 'branch_id' => $this->otherBranch->id])->assertForbidden();
        $this->postJson('/api/v1/finance/expenses', $expense)->assertCreated();
        $this->postJson('/api/v1/finance/expenses', [...$expense, 'branch_id' => $this->otherBranch->id])->assertForbidden();

        Approval::create(['branch_id' => $this->otherBranch->id, 'requested_by' => $this->director->id, 'type' => 'budget', 'title' => 'Private', 'status' => 'pending']);
        $this->getJson('/api/v1/director/dashboard')->assertJsonCount(1, 'branches');
        $this->allow('view_school_dashboard');
        $this->getJson('/api/v1/director/dashboard')->assertJsonCount(2, 'branches')->assertJsonPath('pending_approvals_count', 0);
        $this->patchJson("/api/v1/branches/{$this->otherBranch->id}", ['city' => 'x'])->assertForbidden();
    }

    // ── Requests ─────────────────────────────────────────────────────────────

    public function test_a_hire_request_goes_back_and_forth_and_allows_one_new_teacher(): void
    {
        $this->allow('hire_new_teachers', false); // otherwise they need no request
        $teacher = ['name' => 'New Teacher', 'email' => 'new@example.test', 'branch_id' => $this->branch->id, 'role' => 'teacher', 'password' => 'first-password'];
        $this->as($this->manager)->postJson('/api/v1/staff', $teacher)->assertForbidden();
        $id = $this->postJson('/api/v1/approvals', ['branch_id' => $this->branch->id, 'type' => 'hire', 'title' => 'Physics teacher'])->assertCreated()->json('id');
        Notification::assertSentTo($this->director, PortalEmail::class);
        $this->assertSame(1, AppNotification::where('user_id', $this->director->id)->where('type', 'approval_request')->count());
        $this->postJson('/api/v1/staff', [...$teacher, 'approval_id' => $id])->assertForbidden();
        $this->postJson("/api/v1/approvals/$id/approve")->assertForbidden();
        $this->postJson("/api/v1/approvals/$id/reply", ['requester_reply' => 'x'])->assertStatus(422);

        $this->as($this->director)->postJson("/api/v1/approvals/$id/ask-info", ['director_note' => 'How many hours?'])->assertOk();
        $this->as($this->manager)->postJson("/api/v1/approvals/$id/reply", ['requester_reply' => '20 a week'])->assertOk()->assertJsonPath('status', 'pending');
        $this->as($this->director)->getJson('/api/v1/approvals?status=pending')->assertJsonPath('0.requester_reply', '20 a week')->assertJsonPath('0.director_note', 'How many hours?');
        $this->postJson("/api/v1/approvals/$id/approve")->assertOk();

        $this->as($this->manager)->postJson('/api/v1/staff', [...$teacher, 'approval_id' => $id])->assertCreated();
        $this->assertNotNull(Approval::find($id)->fulfilled_at);
        $this->postJson('/api/v1/staff', [...$teacher, 'email' => 'second@example.test', 'approval_id' => $id])->assertForbidden();
    }

    public function test_managers_decide_only_with_permission_and_never_on_their_own_request(): void
    {
        $this->allow('approve_reject_requests');
        $make = fn (User $by, Branch $branch) => Approval::create(['branch_id' => $branch->id, 'requested_by' => $by->id, 'type' => 'budget', 'title' => 'Lab', 'status' => 'pending'])->id;
        $this->as($this->manager)->postJson('/api/v1/approvals/'.$make($this->manager, $this->branch).'/approve')->assertForbidden();
        $this->postJson('/api/v1/approvals/'.$make($this->director, $this->otherBranch).'/approve')->assertForbidden();
        $this->postJson('/api/v1/approvals/'.$make($this->director, $this->branch).'/approve')->assertOk();
    }

    public function test_classes_are_created_for_a_teacher_of_the_branch(): void
    {
        $class = ['name' => 'Chemistry', 'subject' => 'Chemistry'];
        $stranger = User::factory()->create(['role' => 'teacher', 'branch_id' => $this->otherBranch->id]);
        $this->as($this->manager)->postJson('/api/v1/classes', $class)->assertStatus(422);
        $this->postJson('/api/v1/classes', [...$class, 'teacher_id' => $stranger->id])->assertForbidden();
        $this->postJson('/api/v1/classes', [...$class, 'teacher_id' => $this->teacher->id])->assertCreated()->assertJsonPath('branch_id', $this->branch->id);

        $this->allow('create_classes_schedules', false);
        $this->postJson('/api/v1/classes', [...$class, 'teacher_id' => $this->teacher->id])->assertForbidden();
        $approval = Approval::create(['branch_id' => $this->branch->id, 'requested_by' => $this->manager->id, 'type' => 'class', 'title' => 'Chemistry', 'status' => 'approved']);
        $this->postJson('/api/v1/classes', [...$class, 'teacher_id' => $this->teacher->id, 'approval_id' => $approval->id])->assertCreated();
        $this->as($this->teacher)->postJson('/api/v1/classes', $class)->assertCreated()->assertJsonPath('teacher_id', $this->teacher->id);

        $this->as($this->director)->deleteJson("/api/v1/staff/{$this->teacher->id}")->assertStatus(422); // would delete their classes
        $this->deleteJson("/api/v1/staff/{$this->director->id}")->assertNotFound();
        $this->deleteJson("/api/v1/staff/{$stranger->id}")->assertOk();
    }

    public function test_deleting_a_teacher_hands_over_their_classes_and_keeps_the_school_records(): void
    {
        $class = $this->makeClass();
        $student = User::factory()->create(['role' => 'student', 'branch_id' => $this->branch->id]);
        $class->students()->attach($student->id);
        $assignment = Assignment::create(['school_class_id' => $class->id, 'created_by' => $this->teacher->id, 'title' => 'Essay', 'points' => 10, 'status' => 'published']);
        $grade = Submission::create(['assignment_id' => $assignment->id, 'student_id' => $student->id, 'status' => 'graded', 'score' => 9]);
        $mark = AttendanceRecord::create(['school_class_id' => $class->id, 'student_id' => $student->id, 'marked_by' => $this->teacher->id, 'attendance_date' => '2026-11-10', 'status' => 'present']);
        $colleague = User::factory()->create(['role' => 'teacher', 'branch_id' => $this->branch->id]);
        $stranger = User::factory()->create(['role' => 'teacher', 'branch_id' => $this->otherBranch->id]);
        $token = $this->teacher->createToken('phone')->plainTextToken;
        $url = "/api/v1/staff/{$this->teacher->id}";

        $this->as($this->director)->deleteJson($url)->assertStatus(422);
        foreach ([$this->teacher, $this->manager, $stranger, $student] as $wrong) {
            $this->deleteJson("$url?new_teacher_id={$wrong->id}")->assertStatus(422)->assertJsonValidationErrors(['new_teacher_id' => 'Choose another teacher']);
        }
        $this->assertModelExists($this->teacher);
        $this->assertSame($this->teacher->id, $class->refresh()->teacher_id);

        $this->deleteJson("$url?new_teacher_id={$colleague->id}")->assertOk();
        $this->assertModelMissing($this->teacher);
        $this->assertSame($colleague->id, $class->refresh()->teacher_id);
        foreach ([$assignment, $grade, $mark] as $kept) {
            $this->assertModelExists($kept);
        }
        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/v1/auth/me')->assertUnauthorized();
    }

    public function test_deleting_a_manager_keeps_their_requests_and_announcements(): void
    {
        $leave = Approval::create(['branch_id' => $this->branch->id, 'requested_by' => $this->manager->id, 'staff_id' => $this->teacher->id, 'type' => 'leave', 'title' => 'Leave', 'status' => 'approved', 'needed_from' => '2026-11-11']);
        $announcement = Announcement::create(['created_by' => $this->manager->id, 'branch_id' => $this->branch->id, 'audience' => 'students', 'title' => 'Exams', 'message' => 'Monday', 'status' => 'sent']);

        $this->as($this->manager)->deleteJson("/api/v1/staff/{$this->manager->id}")->assertStatus(422);
        $this->as($this->director)->deleteJson("/api/v1/staff/{$this->manager->id}")->assertOk();
        $this->assertModelMissing($this->manager);
        $this->assertModelExists($announcement);
        $this->assertSame($this->director->id, $leave->refresh()->requested_by);
        $this->getJson("/api/v1/staff/{$this->teacher->id}")->assertOk()->assertJsonPath('on_leave', true);
    }

    public function test_materials_can_be_edited_and_deleted_by_the_class_teacher_only(): void
    {
        $class = $this->makeClass();
        $other = $this->makeClass(['class_code' => 'XYZ789']);
        $id = $this->as($this->teacher)->postJson("/api/v1/classes/{$class->id}/materials", ['unit_name' => 'Unit 1', 'title' => 'Cells', 'type' => 'slides', 'file_url' => 'https://example.test/a.pdf'])->json('id');
        $this->patchJson("/api/v1/classes/{$other->id}/materials/$id", ['title' => 'x'])->assertNotFound();
        $this->patchJson("/api/v1/classes/{$class->id}/materials/$id", ['title' => 'Cell walls'])->assertOk()->assertJsonPath('title', 'Cell walls');
        $stranger = User::factory()->create(['role' => 'teacher']);
        $this->as($stranger)->deleteJson("/api/v1/classes/{$class->id}/materials/$id")->assertForbidden();
        $this->as($this->teacher)->deleteJson("/api/v1/classes/{$class->id}/materials/$id")->assertOk();
    }

    // ── Scheduled work ───────────────────────────────────────────────────────

    public function test_scheduled_announcements_go_out_once_even_after_the_server_slept(): void
    {
        $body = ['audience' => 'teachers', 'title' => 'Meeting', 'message' => 'Hall B', 'scheduled_at' => '2026-11-11T14:00:00+07:00'];
        $id = $this->as($this->director)->postJson('/api/v1/announcements', $body)->assertCreated()->json('id');
        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertSame(0, AppNotification::where('type', 'announcement')->count());

        $this->travelTo('2026-11-11 09:30:00'); // 16:30 at the school, two and a half hours late
        $this->artisan('school:send-due')->assertSuccessful();
        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertSame([$this->teacher->id], AppNotification::where('type', 'announcement')->pluck('user_id')->all());
        $this->getJson("/api/v1/announcements/$id")->assertJsonPath('status', 'sent')->assertJsonPath('delivery.delivered', 1);
    }

    public function test_scheduled_reports_are_emailed_with_the_csv_attached(): void
    {
        $body = ['report_type' => 'attendance', 'frequency' => 'weekly', 'day' => 'Monday', 'time' => '08:00', 'recipient_email' => 'boss@example.test'];
        $this->as($this->director)->postJson('/api/v1/reports/schedules', $body)->assertCreated()->assertJsonPath('next_run_at', '2026-11-16T01:00:00.000000Z');
        $this->travelTo('2026-11-16 00:59:00');
        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertSame(0, Report::count());

        $this->travelTo('2026-11-16 04:00:00');
        $this->artisan('school:send-due')->assertSuccessful();
        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertSame(1, Report::count());
        $this->assertSame(['2026-11-09', '2026-11-15'], [Report::first()->from_date->toDateString(), Report::first()->to_date->toDateString()]);
        Notification::assertSentOnDemand(PortalEmail::class, function (PortalEmail $mail, array $channels, AnonymousNotifiable $to) {
            $file = $mail->toMail($to)->rawAttachments[0];

            return $to->routes['mail'] === 'boss@example.test' && $file['name'] === 'attendance-summary-2026-11-16.csv' && str_contains($file['data'], 'branch,attendance');
        });
        $this->assertSame('2026-11-23 01:00:00', ReportSchedule::first()->next_run_at->toDateTimeString());

        // A manager who loses the permission stops receiving reports.
        $this->allow('export_reports');
        $this->as($this->manager)->postJson('/api/v1/reports/schedules', $body)->assertCreated();
        $this->allow('export_reports', false);
        ReportSchedule::where('created_by', $this->director->id)->delete();
        $this->travelTo('2026-11-23 04:00:00');
        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertSame(1, Report::count());
    }

    public function test_monthly_and_term_report_dates(): void
    {
        $schedule = fn (string $frequency) => new ReportSchedule(['frequency' => $frequency, 'day' => 'Tuesday', 'time' => '07:30']);
        $monthly = $schedule('monthly')->nextRunAfter(now());
        $this->assertSame('2026-12-01 00:30:00', $monthly->toDateTimeString());
        $this->assertSame(['2026-11-01', '2026-11-30'], $schedule('monthly')->period($monthly));
        $termly = $schedule('termly')->nextRunAfter(now()); // Term 1 ends Friday, December 18
        $this->assertSame('2026-12-22 00:30:00', $termly->toDateTimeString());
        $this->assertSame(['2026-09-07', '2026-12-18'], $schedule('termly')->period($termly));
        $this->assertNull($schedule('termly')->nextRunAfter(now()->addYears(3)));
    }

    public function test_due_and_absence_notices_respect_each_students_settings(): void
    {
        [$waiting, $done, $muted] = User::factory()->count(3)->create(['role' => 'student', 'branch_id' => $this->branch->id]);
        $muted->update(['notification_preferences' => ['assignment_due_reminders' => false, 'attendance_alerts' => false]]);
        $class = $this->makeClass();
        $class->enroll([$waiting->id, $done->id, $muted->id]);
        $assignment = Assignment::create(['school_class_id' => $class->id, 'created_by' => $this->teacher->id, 'title' => 'Essay', 'points' => 10, 'due_at' => '2026-11-13T09:00:00+07:00', 'status' => 'published']);
        Submission::create(['assignment_id' => $assignment->id, 'student_id' => $done->id, 'status' => 'turned_in', 'submitted_at' => now()]);

        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertSame(0, AppNotification::count()); // still two days away
        $this->travelTo('2026-11-12 05:00:00');
        $this->artisan('school:send-due')->assertSuccessful();
        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertSame([[$waiting->id, 'Due Fri, Nov 13 at 9:00 AM.']], AppNotification::get()->map(fn ($n) => [$n->user_id, $n->body])->all());

        $records = fn (string $status) => ['attendance_date' => '2026-11-12', 'records' => array_map(fn ($s) => ['student_id' => $s->id, 'status' => $status], [$waiting, $muted])];
        foreach (['present', 'absent', 'absent'] as $status) {
            $this->as($this->teacher)->postJson("/api/v1/classes/{$class->id}/attendance", $records($status))->assertOk();
        }
        $this->assertSame([$waiting->id], AppNotification::where('type', 'attendance')->pluck('user_id')->all());
    }

    public function test_evening_summary_low_attendance_and_overdue_fees(): void
    {
        $this->director->update(['notification_preferences' => ['overdue_fees_alert' => true]]);
        $student = User::factory()->create(['role' => 'student', 'branch_id' => $this->branch->id]);
        $class = $this->makeClass();
        AttendanceRecord::create(['school_class_id' => $class->id, 'student_id' => $student->id, 'marked_by' => $this->teacher->id, 'attendance_date' => '2026-11-11', 'status' => 'absent']);
        FeeInvoice::create(['branch_id' => $this->branch->id, 'student_id' => $student->id, 'title' => 'Term 1', 'amount' => 80, 'paid_amount' => 30, 'due_date' => '2026-11-10', 'status' => 'partial']);
        $types = fn (User $user) => AppNotification::where('user_id', $user->id)->orderBy('type')->pluck('type')->all();

        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertSame([], $types($this->director));
        $this->travelTo('2026-11-11 10:30:00'); // 17:30 at the school
        $this->artisan('school:send-due')->assertSuccessful();
        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertSame(['daily_summary', 'low_attendance', 'overdue_fees'], $types($this->director));
        $this->assertSame(['low_attendance'], $types($this->manager)); // overdue fees are off until switched on
        $this->assertSame('1 invoice is now overdue, 50.00 in total.', AppNotification::where('type', 'overdue_fees')->value('body'));
        Notification::assertSentToTimes($this->director, PortalEmail::class, 1);

        $this->travel(1)->days(); // no attendance that day, and the invoice was already reported
        $this->artisan('school:send-due')->assertSuccessful();
        $this->assertCount(3, $types($this->director));
    }
}
