<?php

namespace Tests\Feature;

use App\Models\Branch;
use App\Models\SchoolClass;
use App\Models\SchoolSetting;
use App\Models\User;
use App\Services\BrowserPush;
use App\Services\Notifier;
use GuzzleHttp\Client;
use GuzzleHttp\Handler\MockHandler;
use GuzzleHttp\HandlerStack;
use GuzzleHttp\Middleware;
use GuzzleHttp\Psr7\Response;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Defer\DeferredCallbackCollection;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\PersonalAccessToken;
use PHPUnit\Framework\Attributes\DataProvider;
use Psr\Http\Client\ClientInterface;
use Psr\Http\Message\RequestInterface;
use Tests\TestCase;

/** A device asks once, and the server tells it what is new. */
class PushTest extends TestCase
{
    use RefreshDatabase;

    private Branch $branch;

    private User $teacher;

    private User $student;

    private User $manager;

    /** @var array<int, array{request: RequestInterface}> what was sent to browsers */
    private array $toBrowsers = [];

    protected function setUp(): void
    {
        parent::setUp();
        Http::preventStrayRequests();
        $this->branch = Branch::create(['name' => 'North', 'city' => 'City', 'address' => 'Street']);
        $person = fn (string $role, string $name) => User::factory()->create(['role' => $role, 'name' => $name, 'branch_id' => $this->branch->id, 'two_factor_enabled' => $role === 'branch_manager']);
        $this->teacher = $person('teacher', 'Ms. Frizzle');
        $this->student = $person('student', 'Arnold');
        $this->manager = $person('branch_manager', 'Mr. Ruhle');
    }

    /** Signs in on a device. Returns the headers of that session. */
    private function device(User $user, string $name = 'phone'): array
    {
        return ['Authorization' => 'Bearer '.$user->createToken($name)->plainTextToken];
    }

    private function send(string $method, string $path, array $body, array $headers)
    {
        $this->app['auth']->forgetGuards(); // every request signs in with its own token

        return $this->json($method, "/api/v1/$path", $body, $headers);
    }

    private function firebase(array|callable $answer = ['name' => 'projects/school/messages/1'], int $status = 200): void
    {
        static $key = null;
        $key ??= (function () {
            $config = tempnam(sys_get_temp_dir(), 'ssl');
            file_put_contents($config, "[req]\ndistinguished_name = dn\n[dn]\n");
            $options = ['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA, 'config' => $config];
            openssl_pkey_export(openssl_pkey_new($options), $pem, null, $options);
            unlink($config);

            return $pem;
        })();
        config(['services.firebase.credentials' => base64_encode(json_encode(['project_id' => 'school', 'client_email' => 'push@school.example.test', 'private_key' => $key]))]);
        Http::fake([
            'oauth2.googleapis.com/token' => Http::response(['access_token' => 'pass']),
            'fcm.googleapis.com/*' => is_callable($answer) ? $answer : Http::response($answer, $status),
        ]);
    }

    /** @return array<int, array<string, mixed>> the messages that went to phones */
    private function toPhones(): array
    {
        return Http::recorded(fn ($request) => str_contains($request->url(), 'fcm.googleapis.com'))->map(fn ($pair) => $pair[0]['message'])->values()->all();
    }

    private function browsers(int ...$answers): void
    {
        $stack = HandlerStack::create(new MockHandler(array_map(fn (int $status) => new Response($status), $answers)));
        $stack->push(Middleware::history($this->toBrowsers));
        $this->app->when(BrowserPush::class)->needs(ClientInterface::class)->give(fn () => new Client(['handler' => $stack, 'http_errors' => false]));
    }

    private function subscription(string $id = 'one'): array
    {
        return ['endpoint' => "https://fcm.googleapis.com/fcm/send/$id", 'keys' => ['p256dh' => BrowserPush::publicKey(), 'auth' => 'AAAAAAAAAAAAAAAAAAAAAA']];
    }

    public function test_a_message_reaches_the_phone_of_the_other_person_only(): void
    {
        $this->firebase();
        $mine = $this->device($this->teacher);
        $theirs = $this->device($this->student);
        SchoolClass::create(['teacher_id' => $this->teacher->id, 'branch_id' => $this->branch->id, 'name' => 'Biology', 'subject' => 'Biology', 'class_code' => 'BIO123'])->students()->attach($this->student->id);
        $this->send('PUT', 'account/push', ['installation_id' => 'teacher-phone'], $mine)->assertOk()->assertJson(['active' => true]);
        $this->send('PUT', 'account/push', ['installation_id' => 'student-phone'], $theirs)->assertOk();

        $chat = $this->send('POST', 'conversations', ['recipient_id' => $this->student->id, 'body' => 'See me after class'], $mine)->assertCreated()->json('id');
        [$message] = $this->toPhones();
        $this->assertSame('student-phone', $message['fid']);
        $this->assertSame(['title' => 'Ms. Frizzle', 'body' => 'See me after class'], $message['notification']);
        $this->assertSame(['type' => 'message', 'conversation_id' => (string) $chat], (array) $message['data']); // Firebase only takes text
        $this->assertSame('news', $message['android']['notification']['channel_id']);

        $this->send('POST', "conversations/$chat/messages", ['body' => str_repeat('long ', 100)], $theirs)->assertCreated();
        $this->assertCount(2, $this->toPhones());
        $this->assertSame('teacher-phone', $this->toPhones()[1]['fid']);
        $this->assertLessThan(210, strlen($this->toPhones()[1]['notification']['body']));

        // Google's pass is used again instead of asking for a new one every time.
        Http::assertSentCount(3);
        Http::assertSent(fn ($request) => ! str_contains($request->url(), 'fcm') || $request->hasHeader('Authorization', 'Bearer pass'));
    }

    public function test_a_group_message_says_which_class_it_is_about(): void
    {
        $this->firebase();
        $class = SchoolClass::create(['teacher_id' => $this->teacher->id, 'branch_id' => $this->branch->id, 'name' => 'Biology', 'subject' => 'Biology', 'class_code' => 'BIO123']);
        $class->students()->attach($this->student->id);
        $this->send('PUT', 'account/push', ['installation_id' => 'student-phone'], $this->device($this->student))->assertOk();
        $this->send('POST', 'conversations', ['school_class_id' => $class->id, 'body' => 'Essay due today'], $this->device($this->teacher))->assertCreated();
        $this->assertSame('Ms. Frizzle · Biology', $this->toPhones()[0]['notification']['title']);
    }

    public function test_notifications_carry_what_they_are_about_and_respect_the_settings(): void
    {
        $this->firebase();
        $this->send('PUT', 'account/push', ['installation_id' => 'student-phone'], $this->device($this->student))->assertOk();
        $notifier = $this->app->make(Notifier::class);

        $notifier->send([$this->student->id], 'assignment', 'New assignment', 'Essay', ['assignment_id' => 7, 'list' => [1]]);
        $this->runDeferred();
        $this->assertSame(['type' => 'assignment', 'assignment_id' => '7'], (array) $this->toPhones()[0]['data']);

        $this->student->update(['notification_preferences' => ['attendance_alerts' => false]]);
        $notifier->send([$this->student->id], 'attendance', 'Marked absent');
        $this->runDeferred();
        $this->assertCount(1, $this->toPhones());
    }

    private function runDeferred(): void
    {
        $this->app->make(DeferredCallbackCollection::class)->invoke();
    }

    public function test_a_phone_without_the_app_is_forgotten_and_other_problems_are_not(): void
    {
        $this->firebase(fn ($request) => match ($request['message']['fid']) {
            'removed' => Http::response(['error' => ['status' => 'NOT_FOUND', 'details' => [['errorCode' => 'UNREGISTERED']]]], 404),
            default => Http::response(['error' => ['message' => 'try later']], 503),
        });
        $removed = $this->student->createToken('a')->accessToken->forceFill(['app_installation_id' => 'removed']);
        $busy = $this->teacher->createToken('b')->accessToken->forceFill(['app_installation_id' => 'busy']);
        $removed->save();
        $busy->save();

        $this->app->make(Notifier::class)->send([$this->student->id, $this->teacher->id], 'announcement', 'Hello', 'School starts at 8');
        $this->runDeferred();
        $this->assertNull($removed->fresh()->app_installation_id);
        $this->assertSame('busy', $busy->fresh()->app_installation_id);
    }

    public function test_a_failing_push_service_never_undoes_the_message(): void
    {
        $this->firebase(['error' => ['message' => 'down']], 500);
        Http::fake(['oauth2.googleapis.com/token' => Http::response([], 500)]);
        $class = SchoolClass::create(['teacher_id' => $this->teacher->id, 'branch_id' => $this->branch->id, 'name' => 'Biology', 'subject' => 'Biology', 'class_code' => 'BIO123']);
        $class->students()->attach($this->student->id);
        $this->send('PUT', 'account/push', ['installation_id' => 'student-phone'], $this->device($this->student))->assertOk();
        $this->send('POST', 'conversations', ['recipient_id' => $this->student->id, 'body' => 'Hi'], $this->device($this->teacher))->assertCreated();
        $this->assertDatabaseHas('messages', ['body' => 'Hi']);
    }

    public function test_without_a_firebase_key_the_app_is_told_to_look_for_news_itself(): void
    {
        $this->send('PUT', 'account/push', ['installation_id' => 'phone'], $this->device($this->student))->assertOk()->assertExactJson(['active' => false]);
        $this->app->make(Notifier::class)->send([$this->student->id], 'announcement', 'Hello', 'School starts at 8');
        $this->runDeferred();
        Http::assertNothingSent();
    }

    public function test_a_device_only_shows_news_of_whoever_used_it_last(): void
    {
        $this->send('PUT', 'account/push', ['installation_id' => 'shared'], $this->device($this->student))->assertOk();
        $this->send('PUT', 'account/push', ['installation_id' => 'shared'], $this->device($this->teacher))->assertOk();
        $this->assertSame([$this->teacher->id], PersonalAccessToken::where('app_installation_id', 'shared')->pluck('tokenable_id')->all());
    }

    public function test_a_phone_still_gets_news_when_the_person_has_to_sign_in_again(): void
    {
        $this->firebase();
        $session = $this->device($this->student);
        $this->send('PUT', 'account/push', ['installation_id' => 'student-phone'], $session)->assertOk();
        $this->travel(config('sanctum.expiration') + 60)->minutes();
        $this->send('GET', 'auth/me', [], $session)->assertUnauthorized();
        $this->app->make(Notifier::class)->send([$this->student->id], 'announcement', 'Hello', 'School starts at 8');
        $this->runDeferred();
        $this->assertCount(1, $this->toPhones());
    }

    public function test_after_signing_out_nothing_arrives(): void
    {
        $this->firebase();
        $session = $this->device($this->student);
        $this->send('PUT', 'account/push', ['installation_id' => 'student-phone'], $session)->assertOk();
        $this->send('POST', 'auth/logout', [], $session)->assertSuccessful();
        $this->app->make(Notifier::class)->send([$this->student->id], 'announcement', 'Hello', 'School starts at 8');
        $this->runDeferred();
        $this->assertSame([], $this->toPhones());
    }

    public function test_the_browser_of_a_manager_gets_encrypted_news_until_the_session_ends(): void
    {
        $this->browsers(201, 410);
        $session = $this->device($this->manager, 'portal');
        $key = $this->send('GET', 'auth/me', [], $session)->assertOk()->json('browser_push_key') ?? $this->fail('The portal needs the key to subscribe.');
        $this->assertSame(BrowserPush::publicKey(), $key);
        $this->send('PUT', 'account/push', ['subscription' => $this->subscription()], $session)->assertOk()->assertJson(['active' => true]);

        $tell = function () {
            $this->app->make(Notifier::class)->send([$this->manager->id], 'support', 'Help needed', 'The secret text');
            $this->runDeferred();
        };
        $tell();
        $request = $this->toBrowsers[0]['request'];
        $this->assertSame('https://fcm.googleapis.com/fcm/send/one', (string) $request->getUri());
        $this->assertSame('aes128gcm', $request->getHeaderLine('Content-Encoding'));
        $this->assertStringContainsString($key, $request->getHeaderLine('Authorization'));
        $this->assertStringNotContainsString('secret', (string) $request->getBody());

        // Idle for too long: someone else may sit at this computer now.
        SchoolSetting::updateOrCreate(['key' => 'security'], ['value' => ['auto_sign_out_minutes' => 30]]);
        $this->travel(31)->minutes();
        $tell();
        $this->assertCount(1, $this->toBrowsers);

        // Without that rule the session still ends after a week.
        SchoolSetting::where('key', 'security')->first()->update(['value' => ['auto_sign_out_minutes' => 0]]);
        $this->travel(8)->days();
        $tell();
        $this->assertCount(1, $this->toBrowsers);
        $this->travelBack();

        $tell(); // the browser took its permission back
        $this->assertCount(2, $this->toBrowsers);
        $this->assertSame(0, PersonalAccessToken::whereNotNull('browser_subscription')->count());
    }

    #[DataProvider('addresses')]
    public function test_the_server_only_sends_to_known_push_services(string $url, bool $allowed): void
    {
        $this->assertSame($allowed, BrowserPush::isPushService($url));
        $this->send('PUT', 'account/push', ['subscription' => [...$this->subscription(), 'endpoint' => $url]], $this->device($this->manager))
            ->assertStatus($allowed ? 200 : 422);
    }

    public static function addresses(): array
    {
        return [
            ['https://fcm.googleapis.com/fcm/send/abc', true],
            ['https://jmt17.google.com/fcm/send/abc', true],
            ['https://updates.push.services.mozilla.com/wpush/v2/abc', true],
            ['https://web.push.apple.com/abc', true],
            ['https://wns2-par02p.notify.windows.com/w/?token=abc', true],
            ['http://fcm.googleapis.com/fcm/send/abc', false],
            ['https://fcm.googleapis.com:8443/abc', false],
            ['https://me@fcm.googleapis.com/abc', false],
            ['https://fcm.googleapis.com.example.test/abc', false],
            ['https://examplegoogleapis.com/abc', false],
            ['https://localhost/abc', false],
            ['https://169.254.169.254/latest', false],
            ['https://example.test/?x=.googleapis.com', false],
            ['https://example.test\\@fcm.googleapis.com/abc', false],
            ['nonsense', false],
        ];
    }

    public function test_wrong_registrations_are_refused(): void
    {
        $session = $this->device($this->manager);
        foreach ([[], ['installation_id' => ['a']], ['installation_id' => "a\nb"], ['subscription' => 'x'], ['subscription' => ['endpoint' => 'https://fcm.googleapis.com/x']],
            ['subscription' => ['endpoint' => 'https://fcm.googleapis.com/x', 'keys' => ['p256dh' => 'short', 'auth' => 'short']]]] as $body) {
            $this->send('PUT', 'account/push', $body, $session)->assertStatus(422);
        }
        $this->send('PUT', 'account/push', ['installation_id' => 'phone'], [])->assertUnauthorized();
    }
}
