<?php

namespace Tests\Feature;

use App\Models\AppNotification;
use App\Models\Assignment;
use App\Models\AttendanceRecord;
use App\Models\Branch;
use App\Models\ConversationParticipant;
use App\Models\CourseMaterial;
use App\Models\HelpArticle;
use App\Models\Message;
use App\Models\SchoolClass;
use App\Models\Submission;
use App\Models\SupportTicket;
use App\Models\User;
use App\Notifications\SupportRequest;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class MobileApiTest extends TestCase
{
    use RefreshDatabase;

    private User $teacher;

    private User $student;

    private User $classmate;

    private SchoolClass $class;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-11-11 09:00:00'); // a Wednesday

        $this->teacher = User::factory()->create(['role' => 'teacher', 'name' => 'Ms. Frizzle']);
        $this->student = User::factory()->create(['role' => 'student', 'name' => 'Avery Anderson', 'guardian_phone' => '012345678']);
        $this->classmate = User::factory()->create(['role' => 'student', 'name' => 'Chloe Kim', 'guardian_phone' => '098765432']);
        $this->class = $this->makeClass($this->teacher);
        $this->class->students()->attach([$this->student->id, $this->classmate->id]);
    }

    private function makeClass(User $teacher, array $attributes = []): SchoolClass
    {
        return SchoolClass::create([
            'teacher_id' => $teacher->id, 'name' => 'AP Biology', 'subject' => 'Biology', 'class_code' => fake()->unique()->bothify('???###'),
            'repeat_days' => ['Mon', 'Wed'], 'starts_at' => '10:00 AM', ...$attributes,
        ])->refresh();
    }

    private function assignment(array $attributes = []): Assignment
    {
        return Assignment::create([
            'school_class_id' => $this->class->id, 'created_by' => $this->teacher->id,
            'title' => 'Photosynthesis Essay', 'points' => 50, 'due_at' => now()->addDay(), 'status' => 'published', ...$attributes,
        ])->refresh();
    }

    private function graded(User $student, float $score, array $attributes = []): Submission
    {
        return Submission::create([
            'assignment_id' => $this->assignment($attributes)->id, 'student_id' => $student->id,
            'status' => 'graded', 'score' => $score, 'feedback' => 'Nice', 'submitted_at' => now(), 'graded_at' => now(),
        ]);
    }

    private function as(User $user): static
    {
        return $this->actingAs($user, 'sanctum');
    }

    public function test_a_password_reset_answers_the_same_for_everyone_while_email_is_down(): void
    {
        config(['mail.default' => 'brevo', 'services.brevo.key' => null]);
        $known = $this->postJson('/api/v1/auth/forgot-password', ['email' => $this->student->email])->assertOk()->json();
        $unknown = $this->postJson('/api/v1/auth/forgot-password', ['email' => 'nobody@school.test'])->assertOk()->json();

        $this->assertSame($unknown, $known);
    }

    public function test_everything_except_auth_and_health_requires_a_token(): void
    {
        $this->get('/api/v1/staff')->assertUnauthorized(); // also without an Accept: application/json header
        $public = ['api/health', 'api/v1', 'api/v1/auth/register', 'api/v1/auth/login', 'api/v1/auth/firebase', 'api/v1/auth/two-factor', 'api/v1/auth/forgot-password', 'api/v1/auth/reset-password'];
        foreach (app('router')->getRoutes() as $route) {
            if (str_starts_with($route->uri(), 'api/') && ! in_array($route->uri(), $public, true)) {
                $this->assertContains('auth:sanctum', $route->gatherMiddleware(), $route->uri());
            }
        }
    }

    public function test_password_reset_flow(): void
    {
        Notification::fake();
        $this->student->createToken('old phone');
        $this->postJson('/api/v1/auth/forgot-password', ['email' => $this->student->email])->assertOk();

        $token = null;
        Notification::assertSentTo($this->student, ResetPassword::class, function ($mail) use (&$token) {
            $token = $mail->token;

            return str_starts_with($mail->toMail($this->student)->actionUrl, config('app.frontend_url').'/#/reset-password?token=');
        });

        $body = ['email' => $this->student->email, 'password' => 'new-password-1', 'password_confirmation' => 'new-password-1'];
        $this->postJson('/api/v1/auth/reset-password', [...$body, 'token' => 'wrong'])->assertStatus(422);
        $this->postJson('/api/v1/auth/reset-password', [...$body, 'token' => $token])->assertOk();
        $this->assertSame(0, $this->student->tokens()->count());
        $this->postJson('/api/v1/auth/login', ['email' => $this->student->email, 'password' => 'new-password-1'])->assertOk();
    }

    public function test_sessions_list_marks_the_current_device(): void
    {
        $login = ['email' => $this->teacher->email, 'password' => 'password', 'device_id' => 'same-browser'];
        $this->postJson('/api/v1/auth/login', [...$login, 'device_name' => 'First tab'])->assertOk();
        $token = $this->postJson('/api/v1/auth/login', [...$login, 'device_name' => 'Chrome on Mac'])->json('token');

        $sessions = collect($this->withToken($token)->getJson('/api/v1/account/sessions')->assertOk()->assertJsonCount(2)->json());
        $this->assertSame('Chrome on Mac', $sessions->firstWhere('is_current', true)['device']);
        $this->assertCount(1, $sessions->where('is_current', true));
    }

    public function test_uploads_and_avatar(): void
    {
        Storage::fake('public');
        $this->as($this->student);
        $upload = fn (string $name) => $this->post('/api/v1/uploads', ['file' => UploadedFile::fake()->create($name, 100, 'application/pdf')], ['Accept' => 'application/json'])
            ->assertCreated()->assertJsonPath('name', $name)->json('url');
        $folder = "/uploads/{$this->student->id}/";
        // People see the file's own name; the random folder keeps the link from being guessed.
        $this->assertMatchesRegularExpression('#'.$folder.'[A-Za-z0-9]{24}/Forces-worksheet-v1-2\.pdf$#', $upload('Forces worksheet v1.2.pdf'));
        $this->assertStringEndsWith('/file.pdf', $upload('កិច្ចការ.pdf'));
        $this->assertLessThan(255, strlen($upload(str_repeat('long name ', 20).'.pdf')));
        $this->assertCount(3, Storage::disk('public')->allFiles($folder));

        $this->post('/api/v1/uploads', ['file' => UploadedFile::fake()->createWithContent('page.html', '<script>1</script>')], ['Accept' => 'application/json'])
            ->assertStatus(422);

        $png = UploadedFile::fake()->createWithContent('me.png', base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));
        $this->assertNotNull($this->post('/api/v1/account/avatar', ['photo' => $png], ['Accept' => 'application/json'])->assertOk()->json('avatar_url'));
        $this->deleteJson('/api/v1/account/avatar')->assertOk()->assertJsonPath('avatar_url', null);
    }

    public function test_class_lists_and_details_work_for_both_roles_without_leaking_guardian_details(): void
    {
        $this->as($this->teacher)->getJson('/api/v1/classes')->assertOk()->assertJsonCount(1)->assertJsonPath('0.students_count', 2);
        $this->as($this->student)->getJson('/api/v1/classes')->assertOk()->assertJsonCount(1);

        foreach (['', '/students'] as $path) {
            $body = $this->as($this->student)->getJson("/api/v1/classes/{$this->class->id}{$path}")->assertOk()->getContent();
            $this->assertStringContainsString('Chloe Kim', $body);
            $this->assertStringNotContainsString('098765432', $body);
            $this->assertStringNotContainsString($this->classmate->email, $body);
        }
    }

    public function test_teacher_roster_sorts_and_summarises(): void
    {
        $this->graded($this->student, 48);
        $this->graded($this->classmate, 30);
        $this->assignment(['due_at' => now()->subDay()]); // missing for both

        $url = "/api/v1/classes/{$this->class->id}/students";
        $this->as($this->teacher)->getJson("$url?sort=grade_desc")->assertOk()
            ->assertJsonPath('total', 2)
            ->assertJsonPath('summary.class_average', 78)
            ->assertJsonPath('students.0.name', 'Avery Anderson')
            ->assertJsonPath('students.0.letter', 'A')
            ->assertJsonPath('students.0.missing_work', 1);
        $this->getJson("$url?sort=attention")->assertJsonPath('students.0.name', 'Chloe Kim')->assertJsonPath('students.0.status', 'at_risk');
        $this->getJson("$url?q=chloe")->assertJsonCount(1, 'students')->assertJsonPath('total', 2);
        $this->getJson("$url/{$this->student->id}")->assertOk()
            ->assertJsonPath('average_grade', 96)
            ->assertJsonFragment(['status' => 'missing'])
            ->assertJsonMissingPath('guardian_phone');
    }

    public function test_other_teachers_and_unenrolled_students_are_kept_out(): void
    {
        $assignment = $this->assignment();
        $outsiders = [User::factory()->create(['role' => 'teacher']), User::factory()->create(['role' => 'student'])];
        foreach ($outsiders as $outsider) {
            foreach (['', '/students', '/overview', '/study-groups', '/attendance'] as $path) {
                $this->as($outsider)->getJson("/api/v1/classes/{$this->class->id}{$path}")->assertForbidden();
            }
            $this->getJson("/api/v1/assignments/{$assignment->id}")->assertForbidden();
        }

        $this->as($this->student)->getJson("/api/v1/classes/{$this->class->id}/students/{$this->classmate->id}")->assertForbidden();
        $this->as($outsiders[0])->patchJson("/api/v1/assignments/{$assignment->id}", ['title' => 'x'])->assertForbidden();
        $this->as($outsiders[0])->postJson("/api/v1/classes/{$this->class->id}/invites", ['emails' => ['a@b.co']])->assertForbidden();
    }

    public function test_join_with_a_formatted_code(): void
    {
        $this->class->update(['class_code' => 'ABC123']);
        $new = User::factory()->create(['role' => 'student']);

        $this->as($new)->postJson('/api/v1/classes/join', ['class_code' => 'abc-123'])->assertOk()->assertJsonPath('students_count', 3);
        $this->postJson('/api/v1/classes/join', ['class_code' => 'NOPE99'])->assertNotFound();
        $this->class->update(['is_archived' => true]);
        $this->postJson('/api/v1/classes/join', ['class_code' => 'ABC123'])->assertNotFound();
        $this->as($this->teacher)->postJson('/api/v1/classes/join', ['class_code' => 'ABC123'])->assertForbidden();
    }

    public function test_invite_and_csv_import(): void
    {
        Mail::fake();
        $known = User::factory()->create(['role' => 'student', 'email' => 'Known@School.edu']);
        $this->as($this->teacher)->postJson("/api/v1/classes/{$this->class->id}/invites", [
            'emails' => ['known@school.edu', 'new@school.edu', $this->teacher->email],
        ])->assertOk()
            ->assertJsonPath('enrolled.0.id', $known->id)
            ->assertJsonPath('invited', ['new@school.edu'])
            ->assertJsonPath('not_emailed', [])
            ->assertJsonPath('skipped', [mb_strtolower($this->teacher->email)]);
        $this->assertSame(1, AppNotification::where('user_id', $known->id)->count());

        $other = User::factory()->create(['role' => 'student', 'email' => 'other@school.edu']);
        $csv = UploadedFile::fake()->createWithContent('students.csv', "\xEF\xBB\xBFName,Email\nOther,other@school.edu\nGhost,ghost@school.edu\n");
        $this->post("/api/v1/classes/{$this->class->id}/students/import", ['file' => $csv], ['Accept' => 'application/json'])->assertOk()
            ->assertJsonPath('enrolled.0.id', $other->id)
            ->assertJsonPath('not_registered', ['ghost@school.edu']);
        $this->assertSame(4, $this->class->students()->count());
    }

    public function test_an_invite_that_was_not_emailed_is_reported(): void
    {
        $known = User::factory()->create(['role' => 'student', 'email' => 'known@school.edu']);
        foreach (['brevo', 'log'] as $mailer) { // without its key, and without any mail service
            config(['mail.default' => $mailer, 'services.brevo.key' => null]);
            $this->as($this->teacher)->postJson("/api/v1/classes/{$this->class->id}/invites", ['emails' => ['known@school.edu', 'new@school.edu']])
                ->assertOk()
                ->assertJsonPath('enrolled.0.id', $known->id)
                ->assertJsonPath('invited', [])
                ->assertJsonPath('not_emailed', ['new@school.edu']);
        }
    }

    public function test_overview_for_teacher_and_student(): void
    {
        $this->assignment();
        AttendanceRecord::create(['school_class_id' => $this->class->id, 'student_id' => $this->student->id, 'marked_by' => $this->teacher->id, 'attendance_date' => today(), 'status' => 'late']);
        AttendanceRecord::create(['school_class_id' => $this->class->id, 'student_id' => $this->classmate->id, 'marked_by' => $this->teacher->id, 'attendance_date' => today(), 'status' => 'absent']);

        $url = "/api/v1/classes/{$this->class->id}/overview";
        $this->as($this->teacher)->getJson($url)->assertOk()
            ->assertJsonPath('attendance_today', ['submitted' => true, 'present' => 1, 'total' => 2])
            ->assertJsonPath('due_this_week', 1);
        $this->as($this->classmate)->getJson($url)->assertOk()
            ->assertJsonPath('absences', 1)->assertJsonPath('attendance_rate', 0)
            ->assertJsonCount(1, 'up_next')->assertJsonMissingPath('class_average');
    }

    public function test_my_grades_and_the_hide_grades_setting(): void
    {
        $submission = $this->graded($this->student, 48);
        $this->graded($this->classmate, 30);
        $url = "/api/v1/classes/{$this->class->id}/my-grades";

        $this->as($this->student)->getJson($url)->assertOk()
            ->assertJsonPath('average_grade', 96)->assertJsonPath('completed', 1)->assertJsonPath('total', 2)
            ->assertJsonPath('top_percent', 50)->assertJsonPath('term_progress.0.month', '2026-11');

        $this->as($this->teacher)->patchJson("/api/v1/classes/{$this->class->id}", ['show_grades_to_students' => false])->assertOk();
        $this->postJson("/api/v1/submissions/{$submission->id}/grade", ['score' => 47])->assertOk();

        $this->as($this->student)->getJson($url)->assertJsonPath('average_grade', null)->assertJsonPath('recent', []);
        $this->getJson("/api/v1/classes/{$this->class->id}/overview")->assertJsonPath('average_grade', null);
        $this->getJson("/api/v1/assignments/{$submission->assignment_id}")->assertOk()->assertJsonMissingPath('submissions.0.score');
        $this->assertStringNotContainsString('"score"', $this->getJson('/api/v1/assignments')->assertOk()->getContent());
        $this->assertStringNotContainsString('47', AppNotification::where('user_id', $this->student->id)->where('type', 'grade')->value('body'));
    }

    public function test_draft_is_hidden_until_published_and_uses_class_defaults(): void
    {
        $this->class->update(['allow_late_submissions' => false]);
        $id = $this->as($this->teacher)->postJson('/api/v1/assignments', [
            'school_class_id' => $this->class->id, 'title' => 'Quiz', 'points' => 10, 'status' => 'draft',
        ])->assertCreated()->assertJsonPath('allow_late_submissions', false)->json('id');

        $this->as($this->student)->getJson("/api/v1/assignments/$id")->assertNotFound();
        $this->assertSame(0, AppNotification::count());

        $this->as($this->teacher)->patchJson("/api/v1/assignments/$id", ['title' => 'Quiz 4'])->assertOk();
        $this->assertSame(0, AppNotification::count());
        $this->patchJson("/api/v1/assignments/$id", ['status' => 'published'])->assertOk();
        $this->patchJson("/api/v1/assignments/$id", ['title' => 'Quiz 5'])->assertOk();
        $this->assertSame(2, AppNotification::count()); // once per student, not on later edits

        $this->as($this->student)->postJson("/api/v1/assignments/$id/submit", ['file_url' => 'https://x.test/a.pdf'])->assertOk();
        $this->as($this->teacher)->patchJson("/api/v1/assignments/$id", ['status' => 'draft'])->assertStatus(422);
        $this->getJson('/api/v1/assignments')->assertJsonPath('0.turned_in_count', 1)->assertJsonPath('0.school_class.students_count', 2);
        $this->getJson('/api/v1/assignments/summary')->assertOk()->assertJsonPath('to_grade', 1)->assertJsonPath('drafts', 0);
    }

    public function test_grade_report_and_csv_export(): void
    {
        $this->student->update(['name' => '=HYPERLINK("x")']);
        $this->graded($this->student, 48);
        $url = "/api/v1/classes/{$this->class->id}/grade-report";

        $this->as($this->teacher)->getJson($url)->assertOk()->assertJsonCount(2)->assertJsonFragment(['grade_percent' => 96]);
        $csv = $this->get("$url/export?format=csv&include_attendance=0")->assertOk()->streamedContent();
        $this->assertStringContainsString("'=HYPERLINK", $csv);
        $this->assertStringNotContainsString('attendance_percent', $csv);
        $this->getJson("$url/export?format=pdf")->assertStatus(422);
    }

    public function test_calendar_feed(): void
    {
        $this->assignment(['due_at' => '2026-11-12T23:59:00+07:00']);
        $this->as($this->student)->postJson('/api/v1/calendar-events', [
            'title' => 'Club', 'type' => 'other', 'event_date' => '2026-11-04', 'starts_at' => '08:00 AM', 'repeat_rule' => 'weekly',
        ])->assertCreated();
        $this->postJson('/api/v1/calendar-events', ['title' => 'x', 'type' => 'other', 'event_date' => '2026-11-04', 'repeat_rule' => 'Every week'])->assertStatus(422);

        $items = $this->getJson('/api/v1/calendar?start=2026-11-09&end=2026-11-15')->assertOk()->json('items');
        $this->assertSame(
            [['class', '2026-11-09'], ['event', '2026-11-11'], ['class', '2026-11-11'], ['assignment', '2026-11-12']],
            array_map(fn ($i) => [$i['kind'], $i['date']], $items),
        );
        $this->getJson('/api/v1/calendar?start=2026-01-01&end=2026-12-31')->assertStatus(422);
    }

    public function test_study_groups(): void
    {
        $id = $this->as($this->student)->postJson("/api/v1/classes/{$this->class->id}/study-groups", ['name' => 'Lab Partners', 'meets_on' => 'Thursday'])
            ->assertCreated()->assertJsonPath('members_count', 1)->json('id');
        $this->as($this->classmate)->getJson("/api/v1/classes/{$this->class->id}/study-groups")->assertJsonPath('0.joined', false);
        $this->postJson("/api/v1/study-groups/$id/join")->assertOk()->assertJsonPath('members_count', 2);
        $this->deleteJson("/api/v1/study-groups/$id/join")->assertOk()->assertJsonPath('members_count', 1);
        $this->as(User::factory()->create(['role' => 'student']))->postJson("/api/v1/study-groups/$id/join")->assertForbidden();
    }

    public function test_a_study_group_goes_on_when_the_student_who_started_it_is_deleted(): void
    {
        $url = "/api/v1/classes/{$this->class->id}/study-groups";
        $shared = $this->as($this->student)->postJson($url, ['name' => 'Lab Partners'])->assertCreated()->json('id');
        $alone = $this->postJson($url, ['name' => 'Just me'])->assertCreated()->json('id');
        $this->as($this->classmate)->postJson("/api/v1/study-groups/$shared/join")->assertOk();
        $this->student->createToken('Phone');

        $this->as(User::factory()->create(['role' => 'school_director']))->deleteJson("/api/v1/students/{$this->student->id}")->assertOk();

        $this->assertModelMissing($this->student);
        $this->assertDatabaseHas('study_groups', ['id' => $shared, 'created_by' => $this->classmate->id]);
        $this->assertDatabaseMissing('study_groups', ['id' => $alone]);
        $this->assertDatabaseMissing('personal_access_tokens', ['tokenable_id' => $this->student->id]);
        $this->as($this->classmate)->getJson($url)->assertJsonCount(1)->assertJsonPath('0.members_count', 1);
    }

    public function test_messaging_contacts_class_groups_and_unread_counts(): void
    {
        $contacts = $this->as($this->teacher)->getJson('/api/v1/contacts')->assertOk()->assertJsonCount(2, 'people')->assertJsonCount(1, 'classes');
        $this->assertStringNotContainsString($this->student->email, $contacts->getContent());
        $this->as($this->student)->getJson('/api/v1/contacts?q=friz')->assertJsonCount(1, 'people')->assertJsonPath('people.0.name', 'Ms. Frizzle');

        $post = ['school_class_id' => $this->class->id, 'body' => 'Essay due today'];
        $this->postJson('/api/v1/conversations', $post)->assertForbidden();
        $id = $this->as($this->teacher)->postJson('/api/v1/conversations', $post)->assertCreated()->assertJsonCount(3, 'participants')->json('id');
        $this->postJson('/api/v1/conversations', $post)->assertCreated()->assertJsonPath('id', $id);

        $body = $this->as($this->student)->getJson('/api/v1/conversations')->assertJsonPath('0.unread_count', 2)->getContent();
        $this->assertStringNotContainsString('098765432', $body);
        $this->postJson("/api/v1/conversations/$id/read")->assertOk();
        $this->getJson('/api/v1/conversations')->assertJsonPath('0.unread_count', 0);
        $this->travel(1)->minutes();
        $this->as($this->teacher)->postJson("/api/v1/conversations/$id/messages", ['body' => 'One more thing'])->assertCreated();
        $this->getJson('/api/v1/conversations')->assertJsonPath('0.unread_count', 0); // own messages are not unread
        $this->as($this->student)->getJson('/api/v1/conversations')->assertJsonPath('0.unread_count', 1);
        $direct = $this->postJson('/api/v1/conversations', ['recipient_id' => $this->teacher->id, 'body' => 'Can I resubmit?'])->assertCreated()->json('id');
        $this->postJson('/api/v1/conversations', ['recipient_id' => $this->teacher->id, 'body' => 'Hello?'])->assertJsonPath('id', $direct)
            ->assertJsonCount(1, 'messages')->assertJsonPath('messages.0.body', 'Hello?'); // the last one, however long the conversation is
        $stranger = User::factory()->create(['role' => 'teacher']);
        $this->postJson('/api/v1/conversations', ['recipient_id' => $stranger->id, 'body' => 'Hi'])->assertForbidden();
        $this->postJson('/api/v1/conversations', ['body' => 'nobody'])->assertStatus(422);
    }

    public function test_a_user_knows_their_conversations_and_sent_messages(): void
    {
        $id = $this->as($this->teacher)->postJson('/api/v1/conversations', ['recipient_id' => $this->student->id, 'body' => 'Well done'])->assertCreated()->json('id');

        $this->assertSame([$id], $this->student->conversations()->pluck('conversations.id')->all());
        $this->assertSame(['Well done'], $this->teacher->sentMessages()->pluck('body')->all());
        $this->assertSame(0, $this->student->sentMessages()->count());

        $row = $this->student->conversationParticipants()->sole();
        $row->update(['last_read_at' => '2026-12-01 08:00:00']);
        $this->assertSame('2026-12-01 08:00:00', $row->fresh()->last_read_at->toDateTimeString());
        $this->assertTrue($row->user->is($this->student));
        $this->assertSame($id, $row->conversation->id);

        $added = ConversationParticipant::create(['conversation_id' => $id, 'user_id' => $this->classmate->id]);
        $this->assertSame($id, $added->conversation->id);
    }

    public function test_notifications_read_all_only_touches_own(): void
    {
        foreach ([$this->student, $this->student, $this->classmate] as $user) {
            AppNotification::create(['user_id' => $user->id, 'title' => 't', 'body' => 'b']);
        }
        $this->as($this->student)->postJson('/api/v1/notifications/read-all')->assertOk()->assertJsonPath('marked_read', 2);
        $this->assertSame(1, AppNotification::whereNull('read_at')->count());
    }

    public function test_help_articles(): void
    {
        $article = HelpArticle::firstWhere('title', 'How do I take attendance?'); // added by a migration
        $this->as($this->teacher)->getJson('/api/v1/support/help-articles?q=TAKE ATTEND')->assertJsonCount(1)->assertJsonPath('0.id', $article->id);
        $this->postJson("/api/v1/support/help-articles/{$article->id}/feedback", ['helpful' => true])->assertOk();
        $this->getJson("/api/v1/support/help-articles/{$article->id}")->assertJsonPath('helpful_count', 1);
    }

    public function test_a_help_request_reaches_every_director(): void
    {
        $director = User::factory()->create(['role' => 'school_director']);
        Notification::fake();
        $this->as($this->student)->postJson('/api/v1/support/tickets', ['topic' => 'Classes', 'subject' => 'Wrong room', 'message' => 'My class shows the old room.'])->assertCreated();
        $this->assertDatabaseHas('app_notifications', ['user_id' => $director->id, 'type' => 'support', 'title' => 'Help request: Wrong room']);
        $mail = (new SupportRequest(SupportTicket::first(), $this->student))->toMail($director);
        $this->assertSame($this->student->email, $mail->replyTo[0][0]);
    }

    public function test_class_cards_show_todays_attendance(): void
    {
        $this->as($this->teacher)->getJson('/api/v1/classes')->assertJsonPath('0.marked_today_count', 0);
        $this->postJson("/api/v1/classes/{$this->class->id}/attendance", ['attendance_date' => '2026-11-11', 'records' => [
            ['student_id' => $this->student->id, 'status' => 'late'], ['student_id' => $this->classmate->id, 'status' => 'absent'],
        ]])->assertOk();
        $this->getJson('/api/v1/classes')->assertJsonPath('0.marked_today_count', 2)->assertJsonPath('0.present_today_count', 1);
    }

    public function test_attendance_can_be_edited_the_same_day(): void
    {
        $url = "/api/v1/classes/{$this->class->id}/attendance";
        foreach (['present', 'absent'] as $status) {
            $this->as($this->teacher)->postJson($url, ['attendance_date' => '2026-11-11', 'records' => [['student_id' => $this->student->id, 'status' => $status]]])->assertOk();
        }
        $this->getJson("$url?date=2026-11-11")->assertJsonPath('summary.absent', 1)->assertJsonPath('summary.present', 0);
    }

    // ── Account ──────────────────────────────────────────────────────────────

    /** A request from one signed-in device. */
    private function device(string $token, string $method, string $path, array $body = []): TestResponse
    {
        $this->app['auth']->forgetGuards(); // or the person of the previous request would still count

        return $this->json($method, "/api/v1/$path", $body, ['Authorization' => "Bearer $token"]);
    }

    public function test_an_account_works_on_one_device_at_a_time(): void
    {
        $signIn = fn (array $extra = [], ?User $user = null) => $this->postJson('/api/v1/auth/login', ['email' => ($user ?? $this->student)->email, 'password' => 'password', ...$extra])->assertOk()->json('token');
        $phone = $signIn(['device_name' => 'Old phone']);
        $someoneElse = $signIn(user: $this->classmate);
        $this->postJson('/api/v1/auth/login', ['email' => $this->student->email, 'password' => 'wrong'])->assertUnauthorized();
        $this->device($phone, 'GET', 'auth/me')->assertOk(); // a failed attempt changes nothing

        $new = $signIn(['device_name' => 'New phone']);
        $this->device($phone, 'GET', 'auth/me')->assertUnauthorized()->assertJsonPath('signed_in_elsewhere', true)
            ->assertJsonPath('message', fn (string $message) => str_contains($message, 'another device'));
        $this->device($new, 'GET', 'auth/me')->assertOk();
        $this->device($someoneElse, 'GET', 'auth/me')->assertOk();
        $this->assertSame(['New phone'], $this->student->tokens()->pluck('name')->all());

        // Signing out yourself is not a sign-in elsewhere.
        $this->device($new, 'POST', 'auth/logout')->assertOk();
        $this->device($new, 'GET', 'auth/me')->assertUnauthorized()->assertJsonMissingPath('signed_in_elsewhere');
    }

    public function test_tabs_of_one_browser_stay_signed_in_together(): void
    {
        $signIn = fn (string $device) => $this->postJson('/api/v1/auth/login', ['email' => $this->teacher->email, 'password' => 'password', 'device_id' => $device])->assertOk()->json('token');
        [$firstTab, $secondTab] = [$signIn('office'), $signIn('office')];
        $this->device($firstTab, 'GET', 'auth/me')->assertOk();
        $this->device($secondTab, 'GET', 'auth/me')->assertOk();

        $home = $signIn('home');
        $this->device($firstTab, 'GET', 'auth/me')->assertUnauthorized();
        $this->device($secondTab, 'GET', 'auth/me')->assertUnauthorized();
        $this->device($home, 'GET', 'auth/me')->assertOk();
    }

    public function test_changing_the_password_signs_out_the_other_devices(): void
    {
        $phone = $this->student->createToken('phone')->plainTextToken;
        $tablet = $this->student->createToken('tablet')->plainTextToken;
        $body = ['current_password' => 'password', 'password' => 'new-password-1', 'password_confirmation' => 'new-password-1'];

        $this->device($phone, 'POST', 'account/password', [...$body, 'current_password' => 'wrong'])->assertStatus(422);
        $this->device($phone, 'POST', 'account/password', [...$body, 'password_confirmation' => 'typo'])->assertStatus(422);
        $this->device($tablet, 'GET', 'auth/me')->assertOk();

        $this->device($phone, 'POST', 'account/password', $body)->assertOk();
        $this->device($tablet, 'GET', 'auth/me')->assertUnauthorized();
        $this->device($phone, 'GET', 'auth/me')->assertOk();
        $this->postJson('/api/v1/auth/login', ['email' => $this->student->email, 'password' => 'password'])->assertUnauthorized();
        $this->postJson('/api/v1/auth/login', ['email' => $this->student->email, 'password' => 'new-password-1'])->assertOk();
    }

    public function test_signing_out_of_one_device_or_all_of_them(): void
    {
        [$phone, $tablet, $laptop] = array_map(fn ($name) => $this->student->createToken($name)->plainTextToken, ['phone', 'tablet', 'laptop']);
        $other = $this->teacher->createToken('phone')->plainTextToken;

        $this->device($phone, 'POST', 'auth/logout')->assertOk();
        $this->device($phone, 'GET', 'auth/me')->assertUnauthorized();
        $this->device($tablet, 'GET', 'auth/me')->assertOk();

        $this->device($tablet, 'POST', 'auth/logout-all')->assertOk();
        $this->device($tablet, 'GET', 'auth/me')->assertUnauthorized();
        $this->device($laptop, 'GET', 'auth/me')->assertUnauthorized();
        $this->device($other, 'GET', 'auth/me')->assertOk();
    }

    public function test_preferences_are_kept(): void
    {
        $choices = ['appearance' => 'dark', 'language' => 'km', 'notification_preferences' => ['attendance_alerts' => false]];
        $this->as($this->student)->patchJson('/api/v1/account/preferences', $choices)->assertOk();
        $this->patchJson('/api/v1/account/preferences', ['appearance' => 'pink'])->assertStatus(422);
        $this->as($this->student->fresh())->getJson('/api/v1/auth/me')->assertJson($choices);
    }

    // ── Classwork ────────────────────────────────────────────────────────────

    public function test_work_can_be_replaced_or_taken_back_until_it_is_graded(): void
    {
        $url = "/api/v1/assignments/{$this->assignment()->id}/submit";
        $this->as($this->student)->deleteJson($url)->assertNotFound();
        $this->postJson($url, ['file_url' => 'https://x.test/a.pdf'])->assertOk();
        $this->deleteJson($url)->assertOk();
        $this->assertSame(0, Submission::count());

        $this->postJson($url, ['file_url' => 'https://x.test/b.pdf'])->assertOk();
        $this->postJson($url, ['file_url' => 'https://x.test/c.pdf'])->assertOk();
        $id = Submission::sole()->id;
        $this->as($this->teacher)->postJson("/api/v1/submissions/$id/grade", ['score' => 5, 'feedback' => 'Too short'])->assertOk();

        // Sending it again would clear the "graded" mark, and with it the protection against taking it back.
        $this->as($this->student)->postJson($url, ['file_url' => 'https://x.test/d.pdf'])->assertStatus(422);
        $this->deleteJson($url)->assertStatus(422);
        $this->assertDatabaseHas('submissions', ['id' => $id, 'status' => 'graded', 'score' => 5, 'feedback' => 'Too short', 'file_url' => 'https://x.test/c.pdf']);
    }

    public function test_the_teacher_sees_who_has_not_turned_in_and_reminds_only_them(): void
    {
        $url = "/api/v1/assignments/{$this->assignment()->id}";
        $this->as($this->student)->postJson("$url/submit", ['google_doc_url' => 'https://docs.test/1'])->assertOk();

        $list = $this->as($this->teacher)->getJson("$url/submissions")->assertOk()->assertJsonCount(2)->json();
        $this->assertEquals([$this->student->id => 'turned_in', $this->classmate->id => 'missing'], array_column($list, 'status', 'student_id'));
        $this->postJson("$url/remind-missing")->assertOk()->assertJsonPath('reminded_count', 1);
        $this->assertSame([$this->classmate->id], AppNotification::where('type', 'assignment_missing')->pluck('user_id')->all());

        $this->as(User::factory()->create(['role' => 'teacher']))->getJson("$url/submissions")->assertForbidden();
        $this->postJson("$url/remind-missing")->assertForbidden();
    }

    public function test_the_teacher_adds_students_of_the_branch(): void
    {
        $new = User::factory()->create(['role' => 'student']);
        $elsewhere = User::factory()->create(['role' => 'student', 'branch_id' => Branch::create(['name' => 'Kep', 'city' => 'Kep', 'address' => 'Beach Rd'])->id]);
        $url = "/api/v1/classes/{$this->class->id}/students";

        foreach ([$this->teacher, $elsewhere] as $wrong) { // nobody is added when one of them is wrong
            $this->as($this->teacher)->postJson($url, ['student_ids' => [$new->id, $wrong->id]])->assertStatus(422);
        }
        $this->as(User::factory()->create(['role' => 'teacher']))->postJson($url, ['student_ids' => [$new->id]])->assertForbidden();
        $this->assertSame(2, $this->class->students()->count());

        $this->as($this->teacher)->postJson($url, ['student_ids' => [$new->id]])->assertOk()->assertJsonCount(3, 'students');
    }

    public function test_materials_are_listed_for_the_class_only(): void
    {
        CourseMaterial::create(['school_class_id' => $this->class->id, 'unit_name' => 'Unit 1', 'title' => 'Cells', 'type' => 'slides', 'file_url' => 'https://x.test/a.pdf']);
        $url = "/api/v1/classes/{$this->class->id}/materials";
        $this->as($this->student)->getJson($url)->assertOk()->assertJsonCount(1)->assertJsonPath('0.title', 'Cells');
        $this->as(User::factory()->create(['role' => 'student']))->getJson($url)->assertForbidden();
    }

    public function test_only_its_own_teacher_can_delete_a_class(): void
    {
        $url = "/api/v1/classes/{$this->class->id}";
        $this->as($this->student)->deleteJson($url)->assertForbidden();
        $this->as(User::factory()->create(['role' => 'teacher']))->deleteJson($url)->assertForbidden();
        $this->assertModelExists($this->class);
        $this->as($this->teacher)->deleteJson($url)->assertOk();
        $this->assertModelMissing($this->class);
    }

    // ── Private to one person ────────────────────────────────────────────────

    public function test_calendar_events_belong_to_the_person_who_made_them(): void
    {
        $event = ['title' => 'Dentist', 'type' => 'other', 'event_date' => '2026-11-12'];
        $id = $this->as($this->student)->postJson('/api/v1/calendar-events', $event)->assertCreated()->json('id');
        $this->as($this->classmate)->getJson('/api/v1/calendar-events')->assertOk()->assertJsonCount(0);
        $this->deleteJson("/api/v1/calendar-events/$id")->assertForbidden();
        $this->as($this->student)->getJson('/api/v1/calendar-events')->assertJsonPath('0.id', $id);
        $this->deleteJson("/api/v1/calendar-events/$id")->assertOk();
        $this->getJson('/api/v1/calendar-events')->assertJsonCount(0);
    }

    public function test_only_the_people_in_a_conversation_can_open_it(): void
    {
        $id = $this->as($this->teacher)->postJson('/api/v1/conversations', ['recipient_id' => $this->student->id, 'body' => 'See me after class'])->assertCreated()->json('id');
        $url = "/api/v1/conversations/$id";
        $this->as($this->student)->getJson("$url/messages")->assertOk()->assertJsonCount(1)
            ->assertJsonPath('0.body', 'See me after class')->assertJsonPath('0.sender.name', 'Ms. Frizzle')->assertJsonMissingPath('0.sender.email');

        $this->as($this->classmate)->getJson("$url/messages")->assertForbidden();
        $this->postJson("$url/messages", ['body' => 'Hi'])->assertForbidden();
        $this->postJson("$url/read")->assertForbidden();
    }

    public function test_an_open_chat_asks_only_for_what_is_new(): void
    {
        $id = $this->as($this->teacher)->postJson('/api/v1/conversations', ['recipient_id' => $this->student->id, 'body' => 'one'])->assertCreated()->json('id');
        $url = "/api/v1/conversations/$id/messages";
        [$two] = array_map(fn (string $body) => $this->postJson($url, ['body' => $body])->assertCreated()->json('id'), ['two', 'three', 'four']);
        // Another conversation never shows up, although its messages are newer.
        $this->postJson('/api/v1/conversations', ['recipient_id' => $this->classmate->id, 'body' => 'for Chloe'])->assertCreated();

        $bodies = fn (string $query) => $this->getJson($url.$query)->assertOk()->json('*.body');
        $this->as($this->student);
        $this->assertSame(['one', 'two', 'three', 'four'], $bodies(''));
        $this->assertSame(['three', 'four'], $bodies("?after=$two"));
        $this->assertSame([], $bodies('?after=999999'));
        $this->getJson("$url?after=$two")->assertJsonPath('0.sender.name', 'Ms. Frizzle')->assertJsonMissingPath('0.sender.email');

        $this->getJson("$url?after=soon")->assertStatus(422);
        $this->getJson("$url?after[]=1")->assertStatus(422);
        $this->as($this->classmate)->getJson("$url?after=0")->assertForbidden();
    }

    public function test_after_a_long_break_the_messages_come_in_parts_without_a_gap(): void
    {
        $id = $this->as($this->teacher)->postJson('/api/v1/conversations', ['recipient_id' => $this->student->id, 'body' => 'first'])->assertCreated()->json('id');
        $first = Message::where('conversation_id', $id)->value('id');
        Message::insert(array_map(fn (int $n) => [
            'conversation_id' => $id, 'sender_id' => $this->teacher->id, 'body' => "$n", 'created_at' => now(), 'updated_at' => now(),
        ], range(1, 501)));

        $part = $this->as($this->student)->getJson("/api/v1/conversations/$id/messages?after=$first")->assertOk()
            ->assertJsonCount(500)->assertJsonPath('0.body', '1')->json();
        $this->getJson("/api/v1/conversations/$id/messages?after={$part[499]['id']}")->assertJsonCount(1)->assertJsonPath('0.body', '501');
        $this->getJson("/api/v1/conversations/$id/messages")->assertJsonCount(500)->assertJsonPath('499.body', '501');
    }

    public function test_notifications_are_private(): void
    {
        [$own, $other] = array_map(fn (User $user) => AppNotification::create(['user_id' => $user->id, 'title' => 't', 'body' => 'b']), [$this->student, $this->classmate]);
        $this->as($this->student)->getJson('/api/v1/notifications')->assertOk()->assertJsonCount(1)->assertJsonPath('0.id', $own->id);
        $this->postJson("/api/v1/notifications/{$own->id}/read")->assertOk();
        $this->postJson("/api/v1/notifications/{$other->id}/read")->assertForbidden();
        $this->assertNotNull($own->fresh()->read_at);
        $this->assertNull($other->fresh()->read_at);
    }
}
