<?php

namespace Tests\Feature;

use App\Models\AcademicYear;
use App\Models\Announcement;
use App\Models\AppNotification;
use App\Models\Approval;
use App\Models\Assignment;
use App\Models\Branch;
use App\Models\CalendarEvent;
use App\Models\Conversation;
use App\Models\CourseMaterial;
use App\Models\Expense;
use App\Models\FeeInvoice;
use App\Models\HelpArticle;
use App\Models\Report;
use App\Models\ReportSchedule;
use App\Models\SchoolClass;
use App\Models\StudyGroup;
use App\Models\Submission;
use App\Models\Term;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/** Goes through all routes, so a new one can't be forgotten. */
class EveryRouteTest extends TestCase
{
    use RefreshDatabase;

    private const PUBLIC = [
        'api/health', 'api/v1', 'api/v1/auth/register', 'api/v1/auth/login', 'api/v1/auth/forgot-password', 'api/v1/auth/reset-password', 'api/v1/auth/two-factor',
    ];

    /** @return array<int, array{string, string}> method and address */
    private function apiRoutes(): array
    {
        $routes = [];
        foreach (Route::getRoutes() as $route) {
            if (str_starts_with($route->uri(), 'api/')) {
                foreach (array_diff($route->methods(), ['HEAD']) as $method) {
                    $routes[] = [$method, $route->uri()];
                }
            }
        }

        return $routes;
    }

    /** One of everything, in a branch of its own. Returns the ids for the addresses. */
    private function school(string $name): array
    {
        $branch = Branch::create(['name' => $name, 'city' => 'City', 'address' => 'Street']);
        $person = fn (string $role) => User::factory()->create(['role' => $role, 'branch_id' => $branch->id, 'two_factor_enabled' => $role === 'branch_manager']);
        [$manager, $teacher, $student] = [$person('branch_manager'), $person('teacher'), $person('student')];
        $class = SchoolClass::create(['teacher_id' => $teacher->id, 'branch_id' => $branch->id, 'name' => 'Biology', 'subject' => 'Biology', 'class_code' => strtoupper(substr(md5($name), 0, 6))])->refresh();
        $class->students()->attach($student->id);
        $assignment = Assignment::create(['school_class_id' => $class->id, 'created_by' => $teacher->id, 'title' => 'Essay', 'points' => 10, 'status' => 'published']);
        $conversation = Conversation::create([]);
        $conversation->participants()->sync([$teacher->id, $student->id]);
        $year = AcademicYear::create(['label' => "$name year"]);
        $schedule = new ReportSchedule(['report_type' => 'attendance', 'branch_id' => $branch->id, 'frequency' => 'weekly', 'day' => 'Monday', 'time' => '08:00', 'recipient_email' => 'a@example.test', 'created_by' => $manager->id]);
        $schedule->next_run_at = now()->addWeek();
        $schedule->save();
        $invoice = FeeInvoice::create(['branch_id' => $branch->id, 'student_id' => $student->id, 'title' => 'T', 'amount' => 10, 'paid_amount' => 4, 'status' => 'partial', 'due_date' => now()]);

        return ['people' => ['branch_manager' => $manager, 'teacher' => $teacher, 'student' => $student], 'ids' => [
            'branch' => $branch->id, 'staff' => $teacher->id, 'student' => $student->id, 'schoolClass' => $class->id, 'assignment' => $assignment->id, 'conversation' => $conversation->id,
            'academicYear' => $year->id, 'schedule' => $schedule->id,
            'submission' => Submission::create(['assignment_id' => $assignment->id, 'student_id' => $student->id, 'status' => 'turned_in', 'submitted_at' => now()])->id,
            'material' => CourseMaterial::create(['school_class_id' => $class->id, 'unit_name' => 'U', 'title' => 'T', 'type' => 'reading', 'file_url' => 'https://example.test/x.pdf'])->id,
            'announcement' => Announcement::create(['created_by' => $manager->id, 'branch_id' => $branch->id, 'audience' => 'all_branches', 'title' => 'T', 'message' => 'M', 'status' => 'sent'])->id,
            'approval' => Approval::create(['branch_id' => $branch->id, 'requested_by' => $manager->id, 'type' => 'hire', 'title' => 'T', 'status' => 'needs_info'])->id,
            'invoice' => $invoice->id,
            'payment' => $invoice->payments()->create(['amount' => 4, 'paid_at' => now()])->id,
            'expense' => Expense::create(['branch_id' => $branch->id, 'category' => 'Rent', 'amount' => 5, 'incurred_on' => now()])->id,
            'report' => Report::create(['type' => 'attendance', 'title' => 'T', 'branch_id' => $branch->id, 'created_by' => $manager->id, 'data' => ['columns' => [], 'rows' => []]])->id,
            'term' => Term::create(['academic_year_id' => $year->id, 'name' => 'T', 'starts_at' => now(), 'ends_at' => now()->addMonth(), 'status' => 'active'])->id,
            'calendarEvent' => CalendarEvent::create(['user_id' => $student->id, 'title' => 'T', 'type' => 'other', 'event_date' => now()])->id,
            'notification' => AppNotification::create(['user_id' => $student->id, 'type' => 'x', 'title' => 'T', 'body' => 'B'])->id,
            'studyGroup' => StudyGroup::create(['school_class_id' => $class->id, 'created_by' => $student->id, 'name' => 'T'])->id,
            'helpArticle' => HelpArticle::first()?->id ?? 1,
        ]];
    }

    private function address(string $uri, array $ids): string
    {
        return '/'.preg_replace_callback('/\{(\w+)\??\}/', fn ($m) => $ids[$m[1]] ?? $this->fail("No example for {{$m[1]}}"), $uri);
    }

    protected function setUp(): void
    {
        parent::setUp();
        Notification::fake();
        Mail::fake();
        Storage::fake('public');
    }

    public function test_only_the_known_routes_work_without_signing_in(): void
    {
        $ids = $this->school('Own')['ids'];
        foreach ($this->apiRoutes() as [$method, $uri]) {
            $status = $this->json($method, $this->address($uri, $ids))->status();
            $this->assertSame(in_array($uri, self::PUBLIC, true), $status !== 401, "$method $uri answered $status");
        }
    }

    public static function roles(): array
    {
        return ['branch manager' => ['branch_manager'], 'teacher' => ['teacher'], 'student' => ['student']];
    }

    #[DataProvider('roles')]
    public function test_nobody_reaches_another_branch(string $role): void
    {
        $this->withoutMiddleware(ThrottleRequests::class);
        $own = $this->school('Own');
        $other = $this->school('Other');
        DB::table('branch_permissions')->insert(DB::table('role_permissions')->pluck('permission_key')->map(fn ($key) => ['branch_id' => $own['ids']['branch'], 'permission_key' => $key, 'allowed' => true])->all());
        $this->actingAs($own['people'][$role], 'sanctum');

        foreach ($this->apiRoutes() as [$method, $uri]) {
            // Help articles belong to everyone, and leaving a study group you aren't in does nothing.
            if (! str_contains($uri, '{') || str_contains($uri, 'helpArticle') || $method.' '.$uri === 'DELETE api/v1/study-groups/{studyGroup}/join') {
                continue;
            }
            $status = $this->json($method, $this->address($uri, $other['ids']))->status();
            $this->assertContains($status, [403, 404], "$role: $method $uri answered $status for another branch");
        }
    }

    #[DataProvider('roles')]
    public function test_no_input_ends_in_a_server_error(string $role): void
    {
        $this->withoutMiddleware(ThrottleRequests::class);
        $school = $this->school('Own');
        $person = $role === 'branch_manager' ? User::factory()->create(['role' => 'school_director']) : $school['people'][$role];
        $fields = [];
        foreach (glob(app_path('Http/Controllers/Api/V1/*.php')) as $file) {
            preg_match_all("/'([a-z_]+)' => \[(?=.*'(?:required|nullable|sometimes)|\.\.\.)/", file_get_contents($file), $found);
            $fields = [...$fields, ...$found[1]];
        }
        $fields = array_values(array_unique($fields));
        $this->assertGreaterThan(50, count($fields));
        $errors = [];

        foreach ([['a' => ['b' => 'c']], [], "x' OR 1=1 --", str_repeat('ក', 300), 99999999999999999, -1, 1e40, true, '2026-02-31', '0'] as $value) {
            foreach ($this->apiRoutes() as [$method, $uri]) {
                if (in_array($method.' '.$uri, ['DELETE api/v1/branches/{branch}', 'POST api/v1/auth/logout', 'POST api/v1/auth/logout-all'], true)) {
                    continue;
                }
                $input = array_fill_keys($fields, $value);
                DB::beginTransaction();
                $this->actingAs($person, 'sanctum');
                $response = $this->json($method, $this->address($uri, $school['ids']).($method === 'GET' ? '?'.http_build_query($input) : ''), $method === 'GET' ? [] : $input);
                DB::rollBack();
                if ($response->getStatusCode() >= 500) {
                    $errors[] = "$method $uri: ".Str::limit((string) ($response->exception ?? null)?->getMessage(), 160);
                }
            }
        }
        $this->assertSame([], array_values(array_unique($errors)));
    }
}
