<?php

namespace Tests\Feature;

use App\Models\AcademicYear;
use App\Models\AppNotification;
use App\Models\Assignment;
use App\Models\AttendanceRecord;
use App\Models\Branch;
use App\Models\BranchPermission;
use App\Models\FeeInvoice;
use App\Models\FeePayment;
use App\Models\RolePermission;
use App\Models\SchoolClass;
use App\Models\Submission;
use App\Models\Term;
use App\Models\User;
use App\Support\SchoolTime;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class PortalApiTest extends TestCase
{
    use RefreshDatabase;

    private User $director;

    private User $manager;

    private User $teacher;

    private User $student;

    private User $otherStudent;

    private Branch $branch;

    private Branch $otherBranch;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-11-11 09:00:00');

        $this->director = User::factory()->create(['role' => 'school_director']);
        $this->branch = Branch::create(['name' => 'Phnom Penh Central', 'city' => 'Phnom Penh', 'address' => 'Street 271']);
        AcademicYear::create(['label' => '2026 to 2027', 'is_current' => true])->terms()
            ->create(['name' => 'Term 1', 'starts_at' => '2026-09-07', 'ends_at' => '2026-12-18', 'status' => 'active']);
        $this->manager = User::factory()->create(['role' => 'branch_manager', 'branch_id' => $this->branch->id, 'two_factor_enabled' => true]); // the default settings require it
        $this->otherBranch = Branch::create(['name' => 'Siem Reap', 'city' => 'Siem Reap', 'address' => 'Sivutha Blvd']);

        $this->teacher = User::factory()->create(['role' => 'teacher', 'branch_id' => $this->branch->id, 'subject' => 'Biology']);
        $this->student = User::factory()->create(['role' => 'student', 'branch_id' => $this->branch->id, 'grade_level' => 'Grade 11']);
        $this->otherStudent = User::factory()->create(['role' => 'student', 'branch_id' => $this->otherBranch->id, 'grade_level' => 'Grade 7']);
        $this->classWithResults($this->teacher, $this->branch, $this->student, 48, 'present');
        $otherTeacher = User::factory()->create(['role' => 'teacher', 'branch_id' => $this->otherBranch->id]);
        $this->classWithResults($otherTeacher, $this->otherBranch, $this->otherStudent, 30, 'absent');
    }

    private function classWithResults(User $teacher, Branch $branch, User $student, float $score, string $attendance): void
    {
        $class = SchoolClass::create(['teacher_id' => $teacher->id, 'branch_id' => $branch->id, 'name' => 'AP Biology', 'subject' => 'Biology', 'class_code' => fake()->unique()->bothify('???###')]);
        $class->students()->attach($student->id);
        $assignment = Assignment::create(['school_class_id' => $class->id, 'created_by' => $teacher->id, 'title' => 'Essay', 'points' => 50]);
        Submission::create(['assignment_id' => $assignment->id, 'student_id' => $student->id, 'status' => 'graded', 'score' => $score, 'graded_at' => now()]);
        AttendanceRecord::create(['school_class_id' => $class->id, 'student_id' => $student->id, 'marked_by' => $teacher->id, 'attendance_date' => today(), 'status' => $attendance]);
    }

    private function as(User $user): static
    {
        return $this->actingAs($user, 'sanctum');
    }

    public function test_every_portal_get_route_responds_for_director_and_manager(): void
    {
        RolePermission::where('permission_key', 'export_reports')->update(['branch_manager_allowed' => true, 'branch_manager_scope' => 'own_branch']);
        $paths = ['director/dashboard', 'director/search?q=a', 'branches', "branches/{$this->branch->id}", "branches/{$this->branch->id}/teachers",
            "branches/{$this->branch->id}/students", "branches/{$this->branch->id}/finance", "branches/{$this->branch->id}/permissions", 'approvals',
            'staff', "staff/{$this->teacher->id}", 'students', 'students/summary', "students/{$this->student->id}", 'academics', 'reports',
            'reports/schedules', 'finance/summary', 'finance/invoices', 'announcements', 'roles-permissions', 'settings/academic-years', 'settings/school',
            'classes', 'assignments', 'contacts', 'calendar?start=2026-11-01&end=2026-11-30'];
        foreach ([$this->director, $this->manager] as $user) {
            foreach ($paths as $path) {
                $this->assertSame(200, $this->as($user)->getJson("/api/v1/$path")->status(), "{$user->role}: $path");
            }
        }
        $this->as($this->teacher)->getJson('/api/v1/students')->assertForbidden();
    }

    public function test_manager_only_sees_own_branch(): void
    {
        $this->as($this->manager);
        $this->getJson('/api/v1/students')->assertJsonCount(1)->assertJsonPath('0.id', $this->student->id);
        $this->getJson('/api/v1/students/summary')->assertJsonPath('enrolled', 1);
        $this->getJson("/api/v1/academics?branch_id={$this->otherBranch->id}")->assertJsonCount(1, 'by_branch')->assertJsonPath('by_branch.0.branch_id', $this->branch->id);
        foreach (['', '/teachers', '/students', '/finance', '/permissions'] as $path) {
            $this->getJson("/api/v1/branches/{$this->otherBranch->id}$path")->assertForbidden();
        }
    }

    public function test_manager_whose_branch_was_deleted_loses_access(): void
    {
        $this->as($this->director)->deleteJson("/api/v1/branches/{$this->branch->id}")->assertOk();
        $this->as($this->manager->fresh())->getJson('/api/v1/director/dashboard')->assertForbidden();
        $this->getJson('/api/v1/students')->assertForbidden();
    }

    public function test_dashboard_figures_stay_empty_until_there_is_something_to_count(): void
    {
        $kpis = fn (User $user) => $this->as($user)->getJson('/api/v1/director/dashboard')->assertOk()->json('kpis');
        $today = SchoolTime::today();
        AttendanceRecord::query()->update(['attendance_date' => $today]);
        $this->assertEquals([50, 78], [$kpis($this->director)['attendance_today'], $kpis($this->director)['average_grade']]);
        $this->assertEquals([100, 96], [$kpis($this->manager)['attendance_today'], $kpis($this->manager)['average_grade']]);

        AttendanceRecord::query()->delete();
        Submission::query()->update(['score' => null]);
        $this->assertSame([null, null], [$kpis($this->director)['attendance_today'], $kpis($this->director)['average_grade']]);
    }

    public function test_student_figures(): void
    {
        $this->as($this->director)->getJson('/api/v1/students/summary')->assertOk()
            ->assertJson(['enrolled' => 2, 'new_this_term' => 2, 'attendance_concerns' => 1, 'average_grade' => 78]);
        $this->getJson("/api/v1/students?branch_id={$this->otherBranch->id}")
            ->assertJsonPath('0.average_grade', 60)->assertJsonPath('0.attendance_rate', 0)->assertJsonPath('0.status', 'at_risk');
        $this->getJson("/api/v1/students/{$this->student->id}")->assertJsonPath('grades_by_subject.0.average', 96);
        $this->getJson('/api/v1/academics')->assertJsonPath('average_by_subject.0.average', 78)
            ->assertJsonPath('grade_distribution.0', ['grade' => 'A', 'min' => 90, 'max' => 100, 'percent' => 50])->assertJsonCount(2, 'by_branch');
    }

    public function test_leave_request_updates_staff_status_and_notifies_the_requester(): void
    {
        $leave = ['branch_id' => $this->branch->id, 'type' => 'leave', 'title' => 'Teacher leave', 'staff_id' => $this->teacher->id, 'needed_from' => '2026-11-10', 'needed_until' => '2026-11-12'];
        $this->as($this->manager)->postJson('/api/v1/approvals', [...$leave, 'staff_id' => $this->otherStudent->id])->assertStatus(422);
        $id = $this->postJson('/api/v1/approvals', $leave)->assertCreated()->json('id');
        $this->getJson("/api/v1/staff/{$this->teacher->id}")->assertJsonPath('on_leave', false)->assertJsonCount(1, 'leave_requests');

        $this->as($this->director)->postJson("/api/v1/approvals/$id/approve")->assertOk();
        $this->assertDatabaseHas('app_notifications', ['user_id' => $this->manager->id, 'type' => 'approval']);
        $this->getJson("/api/v1/staff/{$this->teacher->id}")->assertJsonPath('on_leave', true)
            ->assertJsonPath('teaching_classes.0.average_grade', 96)->assertJsonPath('teaching_classes.0.students_count', 1);
        $this->travelTo('2026-11-13');
        $this->getJson("/api/v1/branches/{$this->branch->id}/teachers")->assertJsonPath('0.on_leave', false)
            ->assertJsonPath('0.classes_count', 1)->assertJsonPath('0.attendance_rate', 100);
    }

    public function test_announcement_delivery_read_resend_and_delete(): void
    {
        $id = $this->as($this->director)->postJson('/api/v1/announcements', ['audience' => 'students', 'title' => 'Spirit Week', 'message' => 'Pajama day'])->assertCreated()->json('id');
        $this->getJson("/api/v1/announcements/$id")->assertJsonPath('delivery', ['delivered' => 2, 'read' => 0, 'not_read' => 2]);

        $this->as($this->student)->getJson('/api/v1/announcements')->assertOk()->assertJsonPath('0.is_read', false);
        $this->postJson("/api/v1/announcements/$id/read")->assertOk();
        $this->getJson('/api/v1/announcements')->assertJsonPath('0.is_read', true);
        $this->getJson("/api/v1/announcements/$id")->assertJsonMissingPath('delivery');

        $this->as($this->manager)->postJson("/api/v1/announcements/$id/resend")->assertForbidden();
        $this->deleteJson("/api/v1/announcements/$id")->assertForbidden();
        $this->as($this->director)->postJson("/api/v1/announcements/$id/resend")->assertJsonPath('sent_to', 1);
        $this->getJson("/api/v1/announcements/$id")->assertJsonPath('delivery', ['delivered' => 2, 'read' => 1, 'not_read' => 1]);

        $own = $this->as($this->manager)->postJson('/api/v1/announcements', ['audience' => 'all_branches', 'title' => 'Own', 'message' => 'Branch only'])->json('id');
        $this->assertFalse(AppNotification::where('title', 'Own')->where('user_id', $this->otherStudent->id)->exists());
        $this->assertTrue(AppNotification::where('title', 'Own')->where('user_id', $this->student->id)->exists());
        $this->deleteJson("/api/v1/announcements/$own")->assertOk();

        $this->postJson('/api/v1/announcements', ['audience' => 'students', 'title' => 'Later', 'message' => 'x', 'scheduled_at' => '2026-12-01'])->assertJsonPath('status', 'scheduled');
        $this->assertDatabaseMissing('app_notifications', ['title' => 'Later']);
    }

    public function test_branch_permission_overrides(): void
    {
        $url = "/api/v1/branches/{$this->branch->id}/permissions";
        $body = ['permissions' => [['permission_key' => 'export_reports', 'allowed' => true]]];
        $this->as($this->manager)->putJson($url, $body)->assertForbidden();
        $row = fn ($response) => collect($response->assertOk()->json())->firstWhere('permission_key', 'export_reports');

        $updated = $row($this->as($this->director)->putJson($url, $body));
        $this->assertTrue($updated['allowed'] && $updated['is_override'] && ! $updated['default_allowed']);
        $this->assertFalse($row($this->getJson("/api/v1/branches/{$this->otherBranch->id}/permissions"))['allowed']);
        $this->assertFalse($row($this->deleteJson($url))['allowed']);
    }

    public function test_finance_payments_feed_monthly_and_branch_figures(): void
    {
        $id = $this->as($this->director)->postJson('/api/v1/finance/invoices', [
            'branch_id' => $this->branch->id, 'student_id' => $this->student->id, 'title' => 'Term 1', 'amount' => 100, 'due_date' => '2026-11-01',
        ])->assertCreated()->json('id');
        $this->getJson('/api/v1/finance/invoices?status=overdue')->assertJsonCount(1);

        $this->travelTo('2026-10-05');
        $this->postJson("/api/v1/finance/invoices/$id/pay", ['paid_amount' => 40])->assertOk()->assertJsonPath('status', 'partial');
        $this->travelTo('2026-11-11');
        $summary = $this->getJson('/api/v1/finance/summary')->assertOk()->json();
        $this->assertSame(['2026-06', '2026-07', '2026-08', '2026-09', '2026-10', '2026-11'], array_column($summary['monthly_collected'], 'month'));
        $this->assertEquals(40, $summary['monthly_collected'][4]['collected']);
        $this->assertEquals(60, collect($summary['by_branch'])->firstWhere('branch_id', $this->branch->id)['overdue']);

        $this->postJson("/api/v1/finance/invoices/$id/pay", ['paid_amount' => 500])->assertJsonPath('status', 'paid');
        $this->assertEquals(100, FeePayment::sum('amount')); // overpayment is capped at the invoice
        $this->as($this->manager)->getJson("/api/v1/branches/{$this->branch->id}/finance")
            ->assertJsonPath('collection_rate', 100)->assertJsonPath('by_grade_level.0.grade_level', 'Grade 11');
        $this->getJson('/api/v1/finance/invoices?status=overdue')->assertJsonCount(0);
    }

    public function test_reports_generate_preview_download_and_scope(): void
    {
        $this->as($this->director);
        foreach (['attendance', 'academics', 'enrollment', 'finance', 'staff', 'overview'] as $type) {
            $report = $this->postJson('/api/v1/reports', ['report_type' => $type, 'term_id' => Term::where('name', 'Term 1')->value('id')])->assertCreated()->json();
            $csv = $this->get("/api/v1/reports/{$report['id']}/download")->assertOk()->streamedContent();
            $this->assertCount(count($report['data']['rows']) + 1, array_filter(explode("\n", $csv)), $type);
        }
        $attendance = $this->postJson('/api/v1/reports', ['report_type' => 'attendance'])->json();
        $this->assertEquals(50, $attendance['data']['summary']['average_attendance']);
        $this->assertSame('Phnom Penh Central', $attendance['data']['summary']['best_branch']['branch']);
        $this->assertSame('Siem Reap', $attendance['data']['summary']['lowest_branch']['branch']);
        $this->assertSame('2026-11-09', $attendance['data']['trend'][0]['week_of']);
        $this->getJson("/api/v1/reports/{$attendance['id']}")->assertOk()->assertJsonPath('data.trend.0.week_of', '2026-11-09');

        $this->postJson('/api/v1/reports/export', ['report_type' => 'finance', 'format' => 'pdf'])->assertStatus(422);
        $this->postJson('/api/v1/reports/export', ['report_type' => 'finance', 'format' => 'csv'])->assertCreated()->assertJsonStructure(['download_path']);

        $this->as($this->manager)->getJson("/api/v1/reports/{$attendance['id']}")->assertForbidden();
        $this->getJson("/api/v1/reports/{$attendance['id']}/download")->assertForbidden();
        $own = $this->postJson('/api/v1/reports', ['report_type' => 'overview', 'branch_id' => $this->otherBranch->id])->assertCreated();
        $own->assertJsonPath('branch_id', $this->branch->id)->assertJsonCount(1, 'data.rows');
        $this->getJson('/api/v1/reports')->assertJsonCount(1);
    }

    public function test_report_schedules(): void
    {
        RolePermission::where('permission_key', 'export_reports')->update(['branch_manager_allowed' => true, 'branch_manager_scope' => 'own_branch']);
        $body = ['report_type' => 'attendance', 'frequency' => 'weekly', 'day' => 'Monday', 'time' => '08:00', 'recipient_email' => 'name@school.edu'];
        $all = $this->as($this->director)->postJson('/api/v1/reports/schedules', $body)->assertCreated()->json('id');
        $own = $this->as($this->manager)->postJson('/api/v1/reports/schedules', $body)->assertCreated()->assertJsonPath('branch_id', $this->branch->id)->json('id');
        $this->getJson('/api/v1/reports/schedules')->assertJsonCount(1);
        $this->deleteJson("/api/v1/reports/schedules/$all")->assertForbidden();
        $this->deleteJson("/api/v1/reports/schedules/$own")->assertOk();
    }

    public function test_academic_years_and_terms(): void
    {
        $this->as($this->director);
        $id = $this->postJson('/api/v1/settings/academic-years', ['label' => '2027 to 2028', 'is_current' => true])->assertCreated()->json('id');
        $years = collect($this->getJson('/api/v1/settings/academic-years')->json());
        $this->assertSame([$id], $years->where('is_current', true)->pluck('id')->values()->all());
        $this->patchJson("/api/v1/settings/academic-years/$id", ['is_current' => false])->assertStatus(422);
        $this->patchJson("/api/v1/settings/academic-years/$id", ['label' => '2027/28'])->assertOk()->assertJsonPath('label', '2027/28')->assertJsonPath('is_current', true);

        $summer = ['academic_year_id' => $id, 'name' => 'Summer', 'starts_at' => '2028-07-03', 'ends_at' => '2028-07-28', 'status' => 'upcoming'];
        $this->postJson('/api/v1/settings/terms', [...$summer, 'ends_at' => '2028-07-01'])->assertStatus(422);
        $this->postJson('/api/v1/settings/terms', $summer)->assertCreated();
        $this->assertDatabaseHas('terms', ['academic_year_id' => $id, 'name' => 'Summer']);

        $term = Term::where('name', 'Term 1')->first();
        $this->patchJson("/api/v1/settings/terms/{$term->id}", ['ends_at' => '2026-01-01'])->assertStatus(422);
        $this->patchJson("/api/v1/settings/terms/{$term->id}", ['ends_at' => '2026-12-20'])->assertOk();
        $this->as($this->manager)->patchJson("/api/v1/settings/terms/{$term->id}", ['name' => 'x'])->assertForbidden();
        $this->postJson('/api/v1/settings/terms', $summer)->assertForbidden();
        $this->patchJson("/api/v1/settings/academic-years/$id", ['label' => 'x'])->assertForbidden();
    }

    public function test_a_class_announcement_is_only_for_that_class(): void
    {
        $class = SchoolClass::where('branch_id', $this->branch->id)->first();
        $schoolmate = User::factory()->create(['role' => 'student', 'branch_id' => $this->branch->id]);
        $body = ['audience' => 'students', 'school_class_id' => $class->id, 'title' => 'Lab moved', 'message' => 'Room 4'];
        $id = $this->as($this->director)->postJson('/api/v1/announcements', $body)->assertCreated()->json('id');

        $this->as($schoolmate)->getJson('/api/v1/announcements')->assertOk()->assertJsonCount(0);
        $this->getJson("/api/v1/announcements/$id")->assertForbidden();
        $this->postJson("/api/v1/announcements/$id/read")->assertForbidden();

        $this->as($this->student)->getJson("/api/v1/announcements/$id")->assertOk();
        $this->postJson("/api/v1/announcements/$id/read")->assertOk();
        $this->as($this->director)->getJson("/api/v1/announcements/$id")->assertJsonPath('delivery', ['delivered' => 1, 'read' => 1, 'not_read' => 0]);
    }

    public function test_finance_figures_are_added_up_by_the_database(): void
    {
        $invoice = fn (User $student, float $amount, float $paid, string $due) => FeeInvoice::create([
            'branch_id' => $student->branch_id, 'student_id' => $student->id, 'title' => 'Term 1',
            'amount' => $amount, 'paid_amount' => $paid, 'due_date' => $due, 'status' => 'partial',
        ]);
        $newStudent = User::factory()->create(['role' => 'student', 'branch_id' => $this->branch->id, 'grade_level' => null]);
        $invoice($this->student, 100.10, 50.05, '2026-11-10'); // overdue since today
        $invoice($this->student, 100.20, 0, '2026-11-11'); // can still be paid today
        $invoice($this->student, 80, 80, '2026-10-01');
        $invoice($newStudent, 19.70, 19.70, '2026-10-01');

        $loaded = 0;
        FeeInvoice::retrieved(function () use (&$loaded) {
            $loaded++;
        });
        $summary = $this->as($this->director)->getJson('/api/v1/finance/summary')->assertOk()
            ->assertJsonPath('fees_collected', 149.75)->assertJsonPath('outstanding', 150.25)->assertJsonPath('collection_rate', 49.9);
        $rows = collect($summary->json('by_branch'))->keyBy('branch_id');
        $this->assertEquals(50.05, $rows[$this->branch->id]['overdue']);
        $this->assertEquals(150.25, $rows[$this->branch->id]['outstanding']);
        $this->assertNull($rows[$this->otherBranch->id]['collection_rate']); // nothing billed isn't 0%

        $this->getJson("/api/v1/branches/{$this->branch->id}/finance")->assertOk()->assertJsonPath('collected', 149.75)
            ->assertJsonPath('by_grade_level.0', ['grade_level' => 'Grade 11', 'collected' => 130.05, 'outstanding' => 150.25, 'collection_rate' => 46.4])
            ->assertJsonPath('by_grade_level.1.grade_level', 'Not set')->assertJsonPath('by_grade_level.1.collected', 19.7);
        $this->getJson("/api/v1/branches/{$this->otherBranch->id}/finance")->assertOk()
            ->assertJsonPath('collection_rate', null)->assertJsonPath('by_grade_level', []);
        $this->assertSame(0, $loaded);
    }

    private function invoice(): int
    {
        return $this->as($this->director)->postJson('/api/v1/finance/invoices', [
            'branch_id' => $this->branch->id, 'student_id' => $this->student->id, 'title' => 'Term 1', 'amount' => 100, 'due_date' => '2026-12-01',
        ])->assertCreated()->json('id');
    }

    public function test_a_paid_invoice_keeps_the_date_it_was_paid(): void
    {
        $url = "/api/v1/finance/invoices/{$this->invoice()}/pay";
        $this->postJson($url, ['paid_amount' => 40])->assertJsonPath('paid_at', null);
        $paidAt = $this->postJson($url, ['paid_amount' => 60])->assertJsonPath('status', 'paid')->json('paid_at');
        $this->assertNotNull($paidAt);
        $this->travel(10)->days();
        $this->postJson($url, ['paid_amount' => 5])->assertOk()->assertJsonPath('paid_at', $paidAt);
        $this->assertEquals(100, FeePayment::sum('amount'));
    }

    public function test_a_payment_can_be_entered_for_an_earlier_day(): void
    {
        $url = "/api/v1/finance/invoices/{$this->invoice()}/pay";
        $this->postJson($url, ['paid_amount' => 40, 'paid_on' => '2026-11-12'])->assertStatus(422); // tomorrow
        $this->postJson($url, ['paid_amount' => 40, 'paid_on' => '2026-10-01'])->assertOk()->assertJsonPath('paid_amount', 40);
        $this->assertStringStartsWith('2026-10-01', FeePayment::first()->paid_at);
        $this->assertEquals([0, 40, 0], array_column(array_slice($this->getJson('/api/v1/finance/summary')->json('monthly_collected'), 3), 'collected'));
        $this->postJson($url, ['paid_amount' => 60, 'paid_on' => '2026-10-31'])->assertOk()->assertJsonPath('status', 'paid');
        $this->assertStringStartsWith('2026-10-31', FeeInvoice::first()->paid_at);
    }

    public function test_an_invoice_shows_its_payments_and_only_the_director_takes_one_back(): void
    {
        $id = $this->invoice();
        $this->postJson("/api/v1/finance/invoices/$id/pay", ['paid_amount' => 30])->assertOk();
        $this->postJson("/api/v1/finance/invoices/$id/pay", ['paid_amount' => 70])->assertOk()->assertJsonPath('status', 'paid');
        $payments = $this->getJson("/api/v1/finance/invoices/$id")->assertOk()->assertJsonPath('student.name', $this->student->name)
            ->assertJsonMissingPath('student.email')->assertJsonPath('payments.0.recorder.name', $this->director->name)->json('payments');
        $this->assertEquals([70, 30], array_column($payments, 'amount'));
        $list = $this->getJson('/api/v1/finance/invoices')->assertOk()->assertJsonCount(1)->json(0);
        $this->assertEquals(['id' => $id, 'amount' => 100, 'paid_amount' => 100, 'status' => 'paid'], array_intersect_key($list, array_flip(['id', 'amount', 'paid_amount', 'status'])));
        $this->assertMatchesRegularExpression('/^\d{4}-\d\d-\d\d$/', $list['due_date']);
        $this->assertSame([$this->student->name, $this->branch->name], [$list['student']['name'], $list['branch']['name']]);
        $this->deleteJson("/api/v1/finance/invoices/$id")->assertStatus(422);

        BranchPermission::create(['branch_id' => $this->branch->id, 'permission_key' => 'edit_fee_structure', 'allowed' => true]);
        $this->as($this->manager)->deleteJson("/api/v1/finance/payments/{$payments[0]['id']}")->assertForbidden();
        $this->as($this->director)->deleteJson("/api/v1/finance/payments/{$payments[0]['id']}")->assertOk()
            ->assertJsonPath('status', 'partial')->assertJsonPath('paid_amount', 30)->assertJsonPath('paid_at', null);
        $this->deleteJson("/api/v1/finance/payments/{$payments[0]['id']}")->assertNotFound();
        $this->deleteJson("/api/v1/finance/payments/{$payments[1]['id']}")->assertOk()->assertJsonPath('status', 'unpaid')->assertJsonPath('paid_amount', 0);
        $this->getJson('/api/v1/finance/summary')->assertJsonPath('fees_collected', 0);

        $this->as($this->manager)->deleteJson("/api/v1/finance/invoices/$id")->assertOk();
        $this->assertDatabaseCount('fee_invoices', 0);
    }

    public function test_cents_add_up_to_a_paid_invoice(): void
    {
        $id = $this->as($this->director)->postJson('/api/v1/finance/invoices', [
            'branch_id' => $this->branch->id, 'student_id' => $this->student->id, 'title' => 'Books', 'amount' => 0.3, 'due_date' => '2026-12-01',
        ])->assertCreated()->json('id');
        $this->postJson("/api/v1/finance/invoices/$id/pay", ['paid_amount' => 0.1])->assertJsonPath('status', 'partial');
        $this->postJson("/api/v1/finance/invoices/$id/pay", ['paid_amount' => 0.2])->assertJsonPath('status', 'paid')->assertJsonPath('paid_amount', 0.3);
    }

    public function test_expenses_are_entered_listed_and_deleted(): void
    {
        $expense = ['branch_id' => $this->branch->id, 'category' => 'Rent', 'description' => 'November', 'amount' => 250.5, 'incurred_on' => '2026-11-01'];
        $this->as($this->director)->postJson('/api/v1/finance/expenses', [...$expense, 'incurred_on' => '2026-11-12'])->assertStatus(422);
        $this->postJson('/api/v1/finance/expenses', [...$expense, 'amount' => 0])->assertStatus(422);
        $id = $this->postJson('/api/v1/finance/expenses', $expense)->assertCreated()->assertJsonPath('branch.name', $this->branch->name)->json('id');
        $other = $this->postJson('/api/v1/finance/expenses', [...$expense, 'branch_id' => $this->otherBranch->id, 'incurred_on' => '2026-11-05'])->assertCreated()->json('id');
        $this->assertSame([$other, $id], array_column($this->getJson('/api/v1/finance/expenses')->assertOk()->json(), 'id'));
        $this->getJson('/api/v1/finance/summary')->assertJsonPath('expenses', 501);
        $this->deleteJson("/api/v1/branches/{$this->otherBranch->id}")->assertStatus(422);

        $this->as($this->manager)->getJson('/api/v1/finance/expenses')->assertJsonCount(1)->assertJsonPath('0.id', $id);
        $this->deleteJson("/api/v1/finance/expenses/$id")->assertForbidden(); // may only look by default
        BranchPermission::create(['branch_id' => $this->branch->id, 'permission_key' => 'edit_fee_structure', 'allowed' => true]);
        $this->deleteJson("/api/v1/finance/expenses/$other")->assertForbidden();
        $this->deleteJson("/api/v1/finance/expenses/$id")->assertOk();
        $this->assertDatabaseCount('expenses', 1);
    }

    public function test_students_and_branches_with_invoices_cannot_be_deleted(): void
    {
        $this->postJson("/api/v1/finance/invoices/{$this->invoice()}/pay", ['paid_amount' => 100])->assertOk();
        $this->deleteJson("/api/v1/branches/{$this->branch->id}")->assertStatus(422);
        $this->as($this->manager)->deleteJson("/api/v1/students/{$this->student->id}")->assertStatus(422);
        $this->assertModelExists($this->student);
        $this->as($this->director)->getJson('/api/v1/finance/summary')->assertJsonPath('fees_collected', 100);

        $new = User::factory()->create(['role' => 'student', 'branch_id' => $this->branch->id]);
        $this->as($this->manager)->deleteJson("/api/v1/students/{$this->otherStudent->id}")->assertForbidden();
        $this->deleteJson("/api/v1/students/{$this->teacher->id}")->assertNotFound();
        $this->deleteJson("/api/v1/students/{$new->id}")->assertOk();
        $this->assertModelMissing($new);
    }

    public function test_the_files_of_a_deleted_student_are_deleted_too(): void
    {
        $id = $this->student->id;
        $url = "/api/v1/students/$id";
        $disk = Storage::disk('public');
        $theirs = ["uploads/$id/abc/essay.pdf", "uploads/$id/def/chat.png", "avatars/$id/me.png"];
        $others = ["avatars/{$id}0/me.png", "uploads/{$this->teacher->id}/abc/exam.pdf", "uploads/{$id}0/abc/essay.pdf"];
        foreach ([...$theirs, ...$others] as $file) {
            $disk->put($file, 'x');
        }
        $this->student->createToken('Phone');

        // Nobody answers at this address. The student stays, or nobody would know that the files are still there.
        config(['filesystems.uploads' => 's3', 'filesystems.disks.s3' => [
            'driver' => 's3', 'key' => 'key', 'secret' => 'secret', 'region' => 'ap-southeast-1', 'bucket' => 'uploads', 'endpoint' => 'http://127.0.0.1:1', 'use_path_style_endpoint' => true, 'retries' => 0,
        ]]);
        $this->as($this->director)->deleteJson($url)->assertStatus(503);
        $this->assertModelExists($this->student);
        $this->assertDatabaseHas('submissions', ['student_id' => $id]);
        $this->assertDatabaseHas('personal_access_tokens', ['tokenable_id' => $id]);

        config(['filesystems.uploads' => 'public']);
        $this->deleteJson($url)->assertOk();
        $this->assertModelMissing($this->student);
        $this->assertEqualsCanonicalizing($others, $disk->allFiles());
    }

    public function test_saving_one_school_setting_keeps_the_others(): void
    {
        $url = '/api/v1/settings/school';
        $this->as($this->director)->putJson($url, ['security' => ['auto_sign_out_minutes' => 15]])->assertOk()
            ->assertJsonPath('security', ['require_two_factor_for_branch_managers' => true, 'auto_sign_out_minutes' => 15]);
        $this->putJson($url, ['security' => []])->assertJsonPath('security.require_two_factor_for_branch_managers', true);
        $this->putJson($url, ['school_profile' => ['school_name' => 'Hun Sen High School']]);
        $this->putJson($url, ['school_profile' => ['phone' => '012 345 678']])
            ->assertJsonPath('school_profile', ['school_name' => 'Hun Sen High School', 'phone' => '012 345 678']);
        // The grading scale is a list, so a shorter one replaces the old one.
        $scale = [['grade' => 'Pass', 'min' => 50, 'max' => 100, 'meaning' => 'Passed'], ['grade' => 'Fail', 'min' => 0, 'max' => 49, 'meaning' => 'Failed']];
        $this->putJson($url, ['grading_scale' => $scale])->assertJsonPath('grading_scale', $scale);
        $this->putJson($url, ['grading_scale' => [['grade' => 'A']]])->assertStatus(422);
        $this->putJson($url, ['grade_levels' => ['Grade 1', 'Grade 2']])->assertJsonPath('grade_levels', ['Grade 1', 'Grade 2'])->assertJsonPath('grading_scale', $scale);
        $this->putJson($url, ['grade_levels' => []])->assertStatus(422);

        $this->as($this->manager)->putJson($url, ['security' => ['require_two_factor_for_branch_managers' => false]])->assertForbidden();
    }

    public function test_grades_follow_the_scale_the_school_saved(): void
    {
        $scale = [['grade' => 'Fail', 'min' => 0, 'max' => 62, 'meaning' => null], ['grade' => 'Pass', 'min' => 62.5, 'max' => 100, 'meaning' => null]];
        $this->as($this->director)->putJson('/api/v1/settings/school', ['grading_scale' => $scale])->assertOk();

        // 96% and 60%. The order in which the scale was saved does not matter.
        $this->getJson('/api/v1/academics')->assertJsonPath('grade_distribution', [
            ['grade' => 'Pass', 'min' => 62.5, 'max' => 100, 'percent' => 50],
            ['grade' => 'Fail', 'min' => 0, 'max' => 62, 'percent' => 50],
        ]);
        $this->getJson("/api/v1/students/{$this->student->id}")->assertJsonPath('letter', 'Pass');
        $this->getJson("/api/v1/students/{$this->otherStudent->id}")->assertJsonPath('letter', 'Fail');
    }

    public function test_rejecting_a_request_needs_a_reason_and_is_final(): void
    {
        $id = $this->as($this->manager)->postJson('/api/v1/approvals', ['branch_id' => $this->branch->id, 'type' => 'budget', 'title' => 'New lab', 'amount' => 900])->assertCreated()->json('id');
        $url = "/api/v1/approvals/$id";
        $this->postJson("$url/reject", ['director_note' => 'x'])->assertForbidden();
        $this->as($this->director)->postJson("$url/reject")->assertStatus(422);
        $this->postJson("$url/reject", ['director_note' => 'Not this year'])->assertOk()->assertJsonPath('status', 'rejected');
        $this->assertDatabaseHas('app_notifications', ['user_id' => $this->manager->id, 'title' => 'Rejected: New lab', 'body' => 'Not this year']);
        $this->postJson("$url/approve")->assertStatus(422);
    }

    public function test_the_role_defaults_apply_to_every_manager(): void
    {
        $url = '/api/v1/roles-permissions';
        $change = fn (string $key) => ['permissions' => [['permission_key' => $key, 'branch_manager_allowed' => false, 'branch_manager_scope' => 'none']]];
        $this->as($this->manager)->putJson($url, $change('view_finance'))->assertForbidden();
        $this->getJson('/api/v1/finance/summary')->assertOk();

        $this->as($this->director)->putJson($url, $change('no_such_permission'))->assertStatus(422);
        $row = collect($this->putJson($url, $change('view_finance'))->assertOk()->json())->firstWhere('permission_key', 'view_finance');
        $this->assertFalse($row['branch_manager_allowed']);
        $this->as($this->manager)->getJson('/api/v1/finance/summary')->assertForbidden();
    }
}
