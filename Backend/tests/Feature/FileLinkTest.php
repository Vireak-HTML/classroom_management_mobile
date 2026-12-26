<?php

namespace Tests\Feature;

use App\Models\Assignment;
use App\Models\Branch;
use App\Models\Conversation;
use App\Models\CourseMaterial;
use App\Models\Message;
use App\Models\SchoolClass;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FileLinkTest extends TestCase
{
    use RefreshDatabase;

    private const PLAIN = 'https://project.supabase.co/storage/v1/object/public/uploads/';

    private const SIGNED = 'https://project.storage.supabase.co/storage/v1/s3/uploads/';

    private User $teacher;

    private User $student;

    private SchoolClass $class;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-11-11 09:00:00');
        // Signing happens on the server itself, so nothing here is sent to a storage.
        config([
            'filesystems.uploads' => 's3',
            'filesystems.uploads_link_hours' => 6,
            'filesystems.disks.s3' => [
                'driver' => 's3', 'key' => 'key', 'secret' => 'secret', 'region' => 'ap-southeast-1', 'bucket' => 'uploads', 'use_path_style_endpoint' => true,
                'endpoint' => 'https://project.storage.supabase.co/storage/v1/s3', 'url' => rtrim(self::PLAIN, '/'),
            ],
        ]);
        $branch = Branch::create(['name' => 'Central', 'city' => 'Phnom Penh', 'address' => 'Street 271']);
        $this->teacher = User::factory()->create(['role' => 'teacher', 'branch_id' => $branch->id]);
        $this->student = User::factory()->create(['role' => 'student', 'branch_id' => $branch->id]);
        $this->class = SchoolClass::create(['teacher_id' => $this->teacher->id, 'branch_id' => $branch->id, 'name' => 'Biology', 'subject' => 'Biology', 'class_code' => 'ABC123'])->refresh();
        $this->class->students()->attach($this->student->id);
    }

    private function as(User $user): static
    {
        return $this->actingAs($user, 'sanctum');
    }

    private function fileOf(User $user, string $name = 'essay.pdf'): string
    {
        return self::PLAIN."uploads/{$user->id}/abcdefghijklmnopqrstuvwx/$name";
    }

    private function assignment(array $data = []): Assignment
    {
        return Assignment::create(['school_class_id' => $this->class->id, 'created_by' => $this->teacher->id, 'title' => 'Essay', 'points' => 10, 'status' => 'published', ...$data]);
    }

    /** @return array<string, string> */
    private function signature(string $url): array
    {
        parse_str(parse_url($url, PHP_URL_QUERY) ?? '', $query);

        return $query;
    }

    public function test_people_get_links_that_stop_working_and_the_database_keeps_the_address(): void
    {
        $assignment = $this->assignment();
        $file = $this->fileOf($this->student);
        $sent = $this->as($this->student)->postJson("/api/v1/assignments/{$assignment->id}/submit", ['file_url' => $file])->assertOk()->json('file_url');
        $this->assertDatabaseHas('submissions', ['file_url' => $file]);

        $this->assertStringStartsWith(self::SIGNED."uploads/{$this->student->id}/abcdefghijklmnopqrstuvwx/essay.pdf?", $sent);
        $query = $this->signature($sent);
        $this->assertSame('20261111T060000Z', $query['X-Amz-Date']);
        $this->assertSame((string) (12 * 3600), $query['X-Amz-Expires']); // until 18:00
        $this->assertStringNotContainsString('secret', $sent);

        // The same link for some hours, so that apps can keep what they loaded, and then another one.
        $seen = fn () => $this->as($this->teacher)->getJson("/api/v1/assignments/{$assignment->id}/submissions")->assertOk()->json('0.file_url');
        $this->travelTo('2026-11-11 11:59:59');
        $this->assertSame($sent, $seen());
        $this->travelTo('2026-11-11 12:00:00');
        $this->assertNotSame($sent, $seen());
    }

    public function test_every_kind_of_file_gets_such_a_link(): void
    {
        $file = $this->fileOf($this->teacher);
        $this->teacher->update(['avatar_url' => self::PLAIN."avatars/{$this->teacher->id}/me.png"]);
        $assignment = $this->assignment(['attachment_url' => $file]);
        CourseMaterial::create(['school_class_id' => $this->class->id, 'unit_name' => 'U', 'title' => 'T', 'type' => 'reading', 'file_url' => $file]);
        $conversation = Conversation::create([]);
        $conversation->participants()->sync([$this->teacher->id, $this->student->id]);
        Message::create(['conversation_id' => $conversation->id, 'sender_id' => $this->teacher->id, 'body' => 'Hi', 'attachment_url' => $file]);

        $this->as($this->student);
        foreach (["assignments/{$assignment->id}", "classes/{$this->class->id}/materials", "conversations/{$conversation->id}/messages", 'classes', 'conversations', 'contacts'] as $path) {
            $answer = $this->getJson("/api/v1/$path")->assertOk()->getContent();
            $this->assertStringContainsString('X-Amz-Signature', $answer, $path);
            $this->assertStringNotContainsString('object\/public', $answer, $path);
        }
    }

    public function test_links_to_other_websites_stay_as_they_are(): void
    {
        $video = 'https://video.example.test/watch?v=1&X-Amz-Signature=2';
        $body = ['unit_name' => 'U', 'title' => 'T', 'type' => 'video', 'file_url' => $video];
        $this->as($this->teacher)->postJson("/api/v1/classes/{$this->class->id}/materials", $body)->assertCreated()->assertJsonPath('file_url', $video);
        $this->postJson("/api/v1/classes/{$this->class->id}/materials", [...$body, 'file_url' => 'https://example.test/'.str_repeat('a', 300)])->assertStatus(422);
        $this->postJson("/api/v1/classes/{$this->class->id}/materials", [...$body, 'file_url' => 'javascript:alert(1)'])->assertStatus(422);
    }

    public function test_a_form_can_send_back_the_link_it_got(): void
    {
        $file = $this->fileOf($this->teacher);
        $assignment = $this->assignment(['attachment_url' => $file]);
        $link = $this->as($this->teacher)->getJson("/api/v1/assignments/{$assignment->id}")->json('attachment_url');
        $this->travel(3)->days(); // also when the form stayed open for too long
        $this->patchJson("/api/v1/assignments/{$assignment->id}", ['title' => 'New', 'attachment_url' => $link])->assertOk();
        $this->assertDatabaseHas('assignments', ['title' => 'New', 'attachment_url' => $file]);

        // Another teacher took over the class, with the files of the first.
        $new = User::factory()->create(['role' => 'teacher', 'branch_id' => $this->teacher->branch_id]);
        $this->class->update(['teacher_id' => $new->id]);
        $this->as($new)->patchJson("/api/v1/assignments/{$assignment->id}", ['title' => 'Newer', 'attachment_url' => $link])->assertOk();
        $this->assertDatabaseHas('assignments', ['title' => 'Newer', 'attachment_url' => $file]);
        $this->patchJson("/api/v1/assignments/{$assignment->id}", ['attachment_url' => null])->assertOk()->assertJsonPath('attachment_url', null);
    }

    public function test_nobody_gets_a_new_link_to_someone_elses_file(): void
    {
        $assignment = $this->assignment();
        $path = "uploads/{$this->teacher->id}/abcdefghijklmnopqrstuvwx/exam.pdf";
        $submit = fn (string $url) => $this->as($this->student)->postJson("/api/v1/assignments/{$assignment->id}/submit", ['file_url' => $url]);
        foreach ([self::PLAIN.$path, self::SIGNED.$path.'?X-Amz-Expires=1&X-Amz-Signature=old', self::PLAIN."avatars/{$this->teacher->id}/me.png"] as $url) {
            $submit($url)->assertStatus(422)->assertJsonValidationErrors('file_url');
        }

        // An address that only looks like their own is kept, but never signed.
        foreach (["uploads/{$this->student->id}/../{$this->teacher->id}/abcdefghijklmnopqrstuvwx/exam.pdf", "uploads/{$this->student->id}/%2e%2e/exam.pdf", '/'.$path] as $trick) {
            foreach ([self::PLAIN, self::SIGNED] as $base) {
                $this->assertStringNotContainsString('X-Amz-Signature', $submit($base.$trick)->content(), $trick);
            }
        }
    }

    public function test_without_the_setting_links_stay_plain(): void
    {
        config(['filesystems.uploads_link_hours' => 0]);
        $assignment = $this->assignment();
        $file = $this->fileOf($this->student);
        $this->as($this->student)->postJson("/api/v1/assignments/{$assignment->id}/submit", ['file_url' => $file])->assertOk()->assertJsonPath('file_url', $file);
        $this->postJson("/api/v1/assignments/{$assignment->id}/submit", ['file_url' => $this->fileOf($this->teacher)])->assertStatus(422);
    }
}
