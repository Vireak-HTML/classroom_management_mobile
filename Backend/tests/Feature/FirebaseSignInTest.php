<?php

namespace Tests\Feature;

use App\Models\Branch;
use App\Models\User;
use App\Services\FirebaseAccounts;
use App\Services\TwoStep;
use DateTimeImmutable;
use GuzzleHttp\Client;
use GuzzleHttp\Handler\MockHandler;
use GuzzleHttp\HandlerStack;
use GuzzleHttp\Middleware;
use GuzzleHttp\Psr7\Response;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Notification;
use Kreait\Firebase\Auth\SignIn\FailedToSignIn;
use Kreait\Firebase\Auth\SignInResult;
use Kreait\Firebase\Auth\UserMetaData;
use Kreait\Firebase\Auth\UserRecord;
use Kreait\Firebase\Contract\Auth;
use Kreait\Firebase\Exception\Auth\EmailExists;
use Kreait\Firebase\Exception\Auth\FailedToVerifyToken;
use Kreait\Firebase\Exception\Auth\RevokedIdToken;
use Kreait\Firebase\Exception\Auth\UserNotFound;
use Lcobucci\JWT\Token\DataSet;
use Lcobucci\JWT\Token\Plain;
use Lcobucci\JWT\Token\Signature;
use Mockery\MockInterface;
use PHPUnit\Framework\Attributes\DataProvider;
use Psr\Http\Message\RequestInterface;
use RuntimeException;
use Tests\TestCase;

/** Firebase says who someone is, and what they may do here stays ours. Nothing in here reaches the real Firebase. */
class FirebaseSignInTest extends TestCase
{
    use RefreshDatabase;

    private MockInterface $firebase;

    /** @var array<int, array{request: RequestInterface}> the accounts that were copied to Firebase */
    private array $imports = [];

    protected function setUp(): void
    {
        parent::setUp();
        $this->firebase = $this->mock(Auth::class);
        $this->imports();
        $this->turnOn();
    }

    private function turnOn(bool $on = true): void
    {
        config(['firebase.sign_in' => $on, 'firebase.projects.app.credentials' => ['project_id' => 'school']]);
    }

    /** What Firebase answers to the next imports. After these, another one fails. */
    private function imports(array ...$answers): void
    {
        $stack = HandlerStack::create(new MockHandler(array_map(fn (array $answer) => new Response(200, [], json_encode($answer)), $answers)));
        $stack->push(Middleware::history($this->imports));
        $this->app->bind(FirebaseAccounts::CLIENT, fn () => new Client(['handler' => $stack, 'base_uri' => 'https://firebase.test/v1/']));
    }

    /** Someone with an account from before, that Firebase knows. */
    private function linked(array $attributes = []): User
    {
        $this->turnOn(false);
        $user = User::factory()->create(['role' => 'student', 'student_code' => User::newStudentCode(), ...$attributes])->forceFill(['firebase_uid' => 'uid-'.uniqid()]);
        $user->save();
        $this->turnOn();

        return $user->refresh();
    }

    private function proof(array $claims = []): Plain
    {
        return new Plain(new DataSet([], ''), new DataSet([
            'sub' => 'google-person', 'email' => 'Dara@Example.test', 'email_verified' => true, 'name' => 'Dara Sok', 'auth_time' => now()->timestamp, ...$claims,
        ], ''), new Signature('x', 'x'));
    }

    private function signIn(array $claims = [], array $body = [])
    {
        $this->firebase->shouldReceive('verifyIdToken')->with('a-token', true)->once()->andReturn($this->proof($claims));
        $this->app['auth']->forgetGuards();

        return $this->postJson('/api/v1/auth/firebase', ['new_student' => true, ...$body], ['Authorization' => 'Bearer a-token']);
    }

    private function record(string $uid, bool $verified): UserRecord
    {
        return new UserRecord($uid, 'x@example.test', $verified, null, null, null, false, new UserMetaData(new DateTimeImmutable, null, null, null), [], null, null, null, [], null, null);
    }

    public static function badTokens(): array
    {
        return [
            'expired, forged or malformed' => [fn () => new FailedToVerifyToken('The token is expired')],
            'revoked' => [fn ($test) => new RevokedIdToken($test->proof())],
        ];
    }

    #[DataProvider('badTokens')]
    public function test_a_token_that_cannot_be_trusted_is_refused_without_details(callable $problem): void
    {
        config(['app.debug' => false]); // as on the real server
        $this->firebase->shouldReceive('verifyIdToken')->once()->andThrow($problem($this));
        $this->postJson('/api/v1/auth/firebase', [], ['Authorization' => 'Bearer x.y.z'])->assertUnauthorized()->assertExactJson(['message' => 'Sign in again.']);
        $this->assertDatabaseCount('users', 0);
    }

    public function test_without_a_token_or_while_it_is_off_nobody_gets_in(): void
    {
        $this->postJson('/api/v1/auth/firebase', ['uid' => 'google-person'])->assertUnauthorized();
        $this->turnOn(false);
        $this->postJson('/api/v1/auth/firebase', [], ['Authorization' => 'Bearer a-token'])->assertUnauthorized();
        $this->firebase->shouldNotHaveReceived('verifyIdToken');
    }

    /** The other tests replace the package, so they would not notice when Laravel can't find it. */
    public function test_the_firebase_package_is_installed(): void
    {
        $this->app->forgetInstance(Auth::class);
        $this->assertTrue($this->app->bound(Auth::class));
        $this->assertTrue(extension_loaded('sodium'), 'The package needs the PHP extension sodium.');
    }

    public function test_the_emulator_never_counts_on_the_real_server(): void
    {
        $_SERVER['FIREBASE_AUTH_EMULATOR_HOST'] = '127.0.0.1:9099';
        try {
            $this->assertTrue(app(FirebaseAccounts::class)->isOn());
            $this->app['env'] = 'production';
            $this->assertFalse(app(FirebaseAccounts::class)->isOn());
        } finally {
            unset($_SERVER['FIREBASE_AUTH_EMULATOR_HOST']);
        }
    }

    public function test_someone_new_becomes_a_student_once_whatever_the_request_says(): void
    {
        $director = $this->linked(['role' => 'school_director']);
        $first = $this->signIn(body: ['role' => 'school_director', 'firebase_uid' => 'other', 'uid' => 'other', 'email' => $director->email, 'branch_id' => 1])->assertCreated();
        $user = User::where('firebase_uid', 'google-person')->sole();
        $this->assertSame(['student', 'dara@example.test', 'Dara Sok', null], [$user->role, $user->email, $user->name, $user->branch_id]);
        $this->assertNotNull($user->student_code);
        $this->assertArrayNotHasKey('firebase_uid', $first->json('user'));

        $this->signIn()->assertOk()->assertJsonPath('user.id', $user->id);
        $this->assertDatabaseCount('users', 2);
        $this->assertSame([], $this->imports); // Firebase already knows them
    }

    public function test_only_the_pages_for_students_make_an_account(): void
    {
        $this->signIn(body: ['new_student' => false])->assertNotFound();
        $this->signIn(['email_verified' => false], ['new_student' => null])->assertForbidden();
        $this->assertDatabaseCount('users', 0);

        $teacher = $this->linked(['role' => 'teacher']);
        $this->signIn(['sub' => $teacher->firebase_uid, 'email' => $teacher->email], ['new_student' => false])->assertOk()->assertJsonPath('user.role', 'teacher');
    }

    public function test_two_first_requests_at_the_same_moment_make_one_account(): void
    {
        $other = null;
        DB::listen(function ($query) use (&$other) {
            if (! $other && str_contains($query->sql, 'firebase_uid')) {
                $other = true;
                DB::table('users')->insert(['firebase_uid' => 'google-person', 'email' => 'dara@example.test', 'name' => 'Dara', 'password' => 'x', 'role' => 'student']);
            }
        });
        $this->signIn()->assertCreated();
        $this->assertDatabaseCount('users', 1);
    }

    public function test_a_new_account_needs_a_confirmed_address(): void
    {
        $this->signIn(['email_verified' => false])->assertForbidden()->assertJson(['email_unverified' => true]);
        $this->assertDatabaseCount('users', 0);

        // Confirming can take a while, and Firebase keeps the time of the sign-in before that.
        $this->signIn(['auth_time' => now()->subMinutes(30)->timestamp])->assertCreated();
    }

    public function test_the_same_email_with_another_uid_never_opens_the_account(): void
    {
        $known = $this->linked(['email' => 'dara@example.test']);
        $this->signIn(['sub' => 'someone-else'])->assertConflict()->assertJsonMissingPath('token');
        $this->turnOn(false);
        $unlinked = User::factory()->create(['email' => 'old@example.test']);
        $this->turnOn();
        $this->signIn(['sub' => 'someone-else', 'email' => 'old@example.test'])->assertConflict();
        $this->assertSame([0, 0], [$known->tokens()->count(), $unlinked->tokens()->count()]);
        $this->assertNull($unlinked->fresh()->firebase_uid);
    }

    public function test_an_old_firebase_sign_in_does_not_bring_back_a_device_that_was_signed_out(): void
    {
        $user = $this->linked();
        $this->signIn(['sub' => $user->firebase_uid, 'email' => $user->email, 'auth_time' => now()->subMinutes(6)->timestamp])->assertUnauthorized();
        $user->createToken('old phone');
        $this->signIn(['sub' => $user->firebase_uid, 'email' => $user->email], ['device_name' => 'new phone'])->assertOk();
        $this->assertSame(['new phone'], $user->tokens()->pluck('name')->all()); // one device at a time
    }

    public function test_google_does_not_skip_two_step_verification(): void
    {
        $manager = $this->linked(['role' => 'branch_manager', 'branch_id' => Branch::create(['name' => 'N', 'city' => 'C', 'address' => 'S'])->id]);
        $twoStep = app(TwoStep::class);
        $secret = $twoStep->start($manager)['secret'];
        $twoStep->confirm($manager->fresh(), TwoStep::codeAt($secret, intdiv(now()->timestamp, 30)));

        $answer = $this->signIn(['sub' => $manager->firebase_uid, 'email' => $manager->email])->assertOk()->assertJsonMissingPath('token')->assertJsonPath('two_factor_required', true);
        $this->travel(2)->minutes();
        $this->postJson('/api/v1/auth/two-factor', ['challenge' => $answer->json('challenge'), 'code' => TwoStep::codeAt($secret, intdiv(now()->timestamp, 30))])
            ->assertOk()->assertJsonPath('user.id', $manager->id);
    }

    public function test_an_address_confirmed_at_firebase_is_taken_over_unless_someone_has_it(): void
    {
        $user = $this->linked(['email' => 'old@example.test']);
        $taken = $this->linked(['email' => 'taken@example.test']);
        $this->signIn(['sub' => $user->firebase_uid, 'email' => $taken->email])->assertOk();
        $this->signIn(['sub' => $user->firebase_uid, 'email' => 'new@example.test', 'email_verified' => false])->assertOk();
        $this->assertSame('old@example.test', $user->fresh()->email);
        $this->signIn(['sub' => $user->firebase_uid, 'email' => 'new@example.test'])->assertOk()->assertJsonPath('user.email', 'new@example.test');
    }

    public function test_only_the_password_at_firebase_opens_a_connected_account(): void
    {
        $user = $this->linked(); // "password" is still in our own table
        $this->firebase->shouldReceive('signInWithEmailAndPassword')->with($user->email, 'password')->andThrow(new FailedToSignIn('INVALID_LOGIN_CREDENTIALS'));
        $this->firebase->shouldReceive('signInWithEmailAndPassword')->with($user->email, 'from-the-reset-email')->andReturn(SignInResult::fromData(['localId' => $user->firebase_uid]));
        $this->firebase->shouldReceive('signInWithEmailAndPassword')->with($user->email, 'of-someone-else')->andReturn(SignInResult::fromData(['localId' => 'other']));

        foreach (['password' => 401, 'of-someone-else' => 401, 'from-the-reset-email' => 200] as $password => $status) {
            $this->postJson('/api/v1/auth/login', ['email' => $user->email, 'password' => $password])->assertStatus($status);
        }
    }

    public function test_a_stranger_gets_the_same_answer_and_problems_at_firebase_never_let_anyone_in(): void
    {
        $this->firebase->shouldReceive('signInWithEmailAndPassword')->with('nobody@example.test', 'x-password')->once()->andReturn(SignInResult::fromData(['localId' => 'only-at-firebase']));
        $this->postJson('/api/v1/auth/login', ['email' => 'nobody@example.test', 'password' => 'x-password'])->assertUnauthorized()->assertExactJson(['message' => 'Invalid email or password.']);

        $user = $this->linked();
        $this->firebase->shouldReceive('signInWithEmailAndPassword')->with($user->email, 'password')->andThrowExceptions([new FailedToSignIn('TOO_MANY_ATTEMPTS_TRY_LATER : wait'), new FailedToSignIn('Sign in failed: timeout')]);
        $this->postJson('/api/v1/auth/login', ['email' => $user->email, 'password' => 'password'])->assertStatus(429);
        $this->postJson('/api/v1/auth/login', ['email' => $user->email, 'password' => 'password'])->assertStatus(503)->assertJsonPath('message', 'The sign-in service can’t be reached. Try again in a moment.');
    }

    public function test_a_student_number_still_works_without_firebase(): void
    {
        $student = User::factory()->create(['role' => 'student', 'student_code' => '12345', 'email' => '12345'.User::PLACEHOLDER_DOMAIN]);
        $this->assertSame([], $this->imports);
        $this->postJson('/api/v1/auth/login', ['email' => '12345', 'password' => 'password'])->assertOk()->assertJsonPath('user.id', $student->id);
        $this->postJson('/api/v1/auth/login', ['email' => '99999', 'password' => 'password'])->assertUnauthorized();
    }

    public function test_every_new_password_goes_to_firebase_or_nowhere(): void
    {
        $user = $this->linked();
        $director = $this->linked(['role' => 'school_director']);
        $this->firebase->shouldReceive('signInWithEmailAndPassword')->andReturnUsing(fn ($email) => SignInResult::fromData(['localId' => User::where('email', $email)->value('firebase_uid')]));
        $saved = [];
        $this->firebase->shouldReceive('updateUser')->times(3)->andReturnUsing(function ($uid, $new) use (&$saved) {
            $saved[] = [$uid, $new];

            return $this->record($uid, false);
        });

        $this->actingAs($user, 'sanctum')->postJson('/api/v1/account/password', ['current_password' => 'x', 'password' => 'river-lamp-81', 'password_confirmation' => 'river-lamp-81'])->assertOk();
        $this->actingAs($director, 'sanctum')->postJson("/api/v1/students/{$user->id}/password", ['current_password' => 'x', 'password' => 'cloud-door-52'])->assertOk();
        $token = app('auth.password')->broker()->createToken($user);
        $this->postJson('/api/v1/auth/reset-password', ['token' => $token, 'email' => $user->email, 'password' => 'stone-bird-37', 'password_confirmation' => 'stone-bird-37'])->assertOk();
        $this->assertSame(array_map(fn ($password) => [$user->firebase_uid, ['password' => $password]], ['river-lamp-81', 'cloud-door-52', 'stone-bird-37']), $saved);

        $this->firebase->shouldReceive('updateUser')->once()->andThrow(new RuntimeException('down'));
        $this->actingAs($user->fresh(), 'sanctum')->postJson('/api/v1/account/password', ['current_password' => 'x', 'password' => 'green-table-64', 'password_confirmation' => 'green-table-64'])->assertStatus(503);
        $this->assertTrue(Hash::check('stone-bird-37', $user->fresh()->password));
    }

    public function test_people_the_school_adds_are_copied_to_firebase_with_only_the_hash(): void
    {
        $director = $this->linked(['role' => 'school_director']);
        $branch = Branch::create(['name' => 'N', 'city' => 'C', 'address' => 'S']);
        $this->imports([], []);
        $this->actingAs($director, 'sanctum');
        $this->firebase->shouldReceive('getUserByEmail')->andThrow(new UserNotFound('new'));
        $this->firebase->shouldReceive('getUser')->andReturn($this->record('x', false));
        $this->firebase->shouldReceive('sendEmailVerificationLink');
        $this->postJson('/api/v1/staff', ['name' => 'Ms. Lim', 'email' => 'lim@example.test', 'password' => 'river-lamp-81', 'branch_id' => $branch->id, 'role' => 'teacher'])->assertCreated();
        $student = ['first_name' => 'Bopha', 'last_name' => 'Keo', 'grade_level' => '7', 'branch_id' => $branch->id, 'password' => 'river-lamp-81'];
        $noEmail = $this->postJson('/api/v1/students', $student)->assertCreated()->json('id');
        $this->assertCount(1, $this->imports);

        $request = $this->imports[0]['request'];
        $this->assertSame('/v1/projects/school/accounts:batchCreate', $request->getUri()->getPath());
        $sent = json_decode((string) $request->getBody(), true);
        $lim = User::where('email', 'lim@example.test')->sole();
        $this->assertSame([$lim->firebase_uid, 'lim@example.test', false], [$sent['users'][0]['localId'], $sent['users'][0]['email'], $sent['users'][0]['emailVerified']]);
        $this->assertSame($lim->password, base64_decode(strtr($sent['users'][0]['passwordHash'], '-_', '+/')));
        $this->assertStringNotContainsString('river-lamp-81', (string) $request->getBody());

        // The school adds the address later.
        $this->patchJson("/api/v1/students/$noEmail", ['email' => 'bopha@example.test'])->assertOk();
        $this->assertCount(2, $this->imports);
        $this->assertNotNull(User::find($noEmail)->firebase_uid);
    }

    public function test_nobody_is_added_while_firebase_does_not_answer(): void
    {
        $director = $this->linked(['role' => 'school_director']);
        $branch = Branch::create(['name' => 'N', 'city' => 'C', 'address' => 'S']);
        $this->actingAs($director, 'sanctum')->postJson('/api/v1/staff', ['name' => 'Ms. Lim', 'email' => 'lim@example.test', 'password' => 'river-lamp-81', 'branch_id' => $branch->id, 'role' => 'teacher'])
            ->assertStatus(503);
        $this->assertDatabaseMissing('users', ['email' => 'lim@example.test']);
    }

    public function test_someone_the_school_adds_gets_an_email_to_confirm_their_address(): void
    {
        Notification::fake();
        $this->imports([], [], []);
        $branch = Branch::create(['name' => 'N', 'city' => 'C', 'address' => 'S']);
        $person = ['password' => 'river-lamp-81', 'branch_id' => $branch->id];
        $this->firebase->shouldReceive('getUserByEmail')->times(4)->andThrow(new UserNotFound('new'));
        $this->firebase->shouldReceive('getUser')->andReturn($this->record('x', false));
        $this->actingAs($this->linked(['role' => 'school_director']), 'sanctum');

        $this->firebase->shouldReceive('sendEmailVerificationLink')->with('lim@example.test')->once();
        $id = $this->postJson('/api/v1/staff', [...$person, 'name' => 'Ms. Lim', 'email' => 'lim@example.test', 'role' => 'teacher'])
            ->assertCreated()->assertJsonPath('email_verified_at', null)->json('id');
        $this->assertNotNull(User::find($id)->invited_at);
        $this->postJson("/api/v1/staff/$id/invite")->assertStatus(429); // just sent
        $this->travel(2)->minutes();
        $this->firebase->shouldReceive('sendEmailVerificationLink')->with('lim@example.test')->once();
        $this->postJson("/api/v1/staff/$id/invite")->assertOk();

        $this->firebase->shouldReceive('sendEmailVerificationLink')->with('dara@example.test')->once();
        $student = [...$person, 'first_name' => 'Dara', 'last_name' => 'Sok', 'grade_level' => 'Grade 7'];
        $this->postJson('/api/v1/students', [...$student, 'email' => 'dara@example.test'])->assertCreated();
        // Nobody to write to, and someone who can't sign in anywhere yet.
        $this->postJson('/api/v1/students', $student)->assertCreated()->assertJsonMissingPath('invited_at');
        $this->postJson('/api/v1/staff', [...$person, 'name' => 'Mr. Chea', 'email' => 'chea@example.test', 'role' => 'staff'])->assertCreated()->assertJsonMissingPath('invited_at');

        // A manager gets no password from the school.
        $this->imports([]);
        $this->firebase->shouldReceive('sendEmailVerificationLink')->with('nary@example.test')->once();
        $this->postJson('/api/v1/branches', ['name' => 'North', 'city' => 'Phnom Penh', 'address' => 'Street 1', 'student_capacity' => 100, 'manager_email' => 'nary@example.test'])
            ->assertCreated()->assertJsonPath('invite_sent', true);
        Notification::assertNothingSent();
    }

    public function test_a_student_gets_that_email_too_when_the_school_adds_the_address_later(): void
    {
        $this->imports([]);
        $student = User::factory()->create(['role' => 'student', 'student_code' => '10422', 'email' => '10422'.User::PLACEHOLDER_DOMAIN, 'email_verified_at' => null]);
        $this->firebase->shouldReceive('getUser')->andReturn($this->record('x', false));
        $this->firebase->shouldReceive('sendEmailVerificationLink')->with('dara@example.test')->once();
        $this->actingAs($this->linked(['role' => 'school_director']), 'sanctum');
        $this->patchJson("/api/v1/students/{$student->id}", ['email' => 'dara@example.test'])->assertOk();
        $this->patchJson("/api/v1/students/{$student->id}", ['grade_level' => 'Grade 8'])->assertOk(); // no second email
    }

    public function test_a_problem_with_that_email_does_not_stop_the_school(): void
    {
        $this->imports([]);
        $this->firebase->shouldReceive('getUserByEmail')->andThrow(new UserNotFound('new'));
        $this->firebase->shouldReceive('getUser')->andReturn($this->record('x', false));
        $this->firebase->shouldReceive('sendEmailVerificationLink')->twice()->andThrow(new RuntimeException('quota'));
        $this->actingAs($this->linked(['role' => 'school_director']), 'sanctum');
        $id = $this->postJson('/api/v1/staff', ['name' => 'Ms. Lim', 'email' => 'lim@example.test', 'password' => 'river-lamp-81', 'branch_id' => Branch::create(['name' => 'N', 'city' => 'C', 'address' => 'S'])->id, 'role' => 'teacher'])
            ->assertCreated()->assertJsonMissingPath('invited_at')->json('id');
        $this->postJson("/api/v1/staff/$id/invite")->assertStatus(502);
    }

    public function test_the_school_can_add_someone_who_tried_google_before(): void
    {
        $director = $this->linked(['role' => 'school_director']);
        $teacher = ['name' => 'Ms. Lim', 'password' => 'river-lamp-81', 'branch_id' => Branch::create(['name' => 'N', 'city' => 'C', 'address' => 'S'])->id, 'role' => 'teacher'];
        $this->firebase->shouldReceive('getUserByEmail')->with('lim@example.test')->once()->andReturn($this->record('google-person', true));
        $this->firebase->shouldReceive('updateUser')->with('google-person', ['password' => 'river-lamp-81'])->once()->andReturn($this->record('google-person', true));
        $this->firebase->shouldReceive('getUser')->with('google-person')->andReturn($this->record('google-person', true));
        $this->firebase->shouldNotReceive('sendEmailVerificationLink'); // Google vouched for the address already
        $this->actingAs($director, 'sanctum')->postJson('/api/v1/staff', [...$teacher, 'email' => 'lim@example.test'])->assertCreated();
        $this->assertSame([], $this->imports);
        $this->signIn(['email' => 'lim@example.test'], ['new_student' => false])->assertOk()->assertJsonPath('user.role', 'teacher');

        // But not with the sign-in of someone who has an account here.
        $this->firebase->shouldReceive('getUserByEmail')->with('other@example.test')->twice()->andReturn($this->record('google-person', true));
        $this->imports(['error' => [['message' => 'email exists']]]);
        $this->actingAs($director, 'sanctum')->postJson('/api/v1/staff', [...$teacher, 'email' => 'other@example.test'])->assertUnprocessable()->assertJsonValidationErrors('email');
    }

    public function test_nobody_can_choose_a_password_for_a_confirmed_address_by_signing_up(): void
    {
        $this->imports(['error' => [['message' => 'email exists']]]);
        $this->firebase->shouldReceive('getUserByEmail')->with('lim@example.test')->once()->andReturn($this->record('google-person', true));
        $this->firebase->shouldNotReceive('updateUser');
        $this->postJson('/api/v1/auth/register', ['name' => 'X', 'email' => 'lim@example.test', 'password' => 'river-lamp-81', 'password_confirmation' => 'river-lamp-81'])
            ->assertUnprocessable()->assertJsonValidationErrors('email');
    }

    public function test_an_unconfirmed_sign_up_cannot_keep_an_address_and_a_confirmed_one_can(): void
    {
        $this->imports(['error' => [['message' => 'email exists']]], []);
        $this->firebase->shouldReceive('getUserByEmail')->with('lim@example.test')->once()->andReturn($this->record('stranger', false));
        $this->firebase->shouldReceive('deleteUser')->with('stranger')->once();
        $this->assertNotNull(User::factory()->create(['email' => 'lim@example.test'])->firebase_uid);

        $user = $this->linked();
        $this->firebase->shouldReceive('signInWithEmailAndPassword')->andReturn(SignInResult::fromData(['localId' => $user->firebase_uid]));
        $this->firebase->shouldReceive('updateUser')->with($user->firebase_uid, ['email' => 'owned@example.test', 'emailVerified' => false])->once()->andThrow(new EmailExists('x'));
        $this->firebase->shouldReceive('getUserByEmail')->with('owned@example.test')->once()->andReturn($this->record('owner', true));
        $this->actingAs($user, 'sanctum')->patchJson('/api/v1/account/profile', ['email' => 'owned@example.test', 'current_password' => 'x'])->assertUnprocessable()->assertJsonValidationErrors('email');
        $this->assertDatabaseMissing('users', ['email' => 'owned@example.test']);
    }

    public function test_changing_the_email_and_deleting_someone_reach_firebase(): void
    {
        $user = $this->linked();
        $this->firebase->shouldReceive('signInWithEmailAndPassword')->andReturn(SignInResult::fromData(['localId' => $user->firebase_uid]));
        $this->firebase->shouldReceive('updateUser')->with($user->firebase_uid, ['email' => 'new@example.test', 'emailVerified' => false])->once()->andReturn($this->record('x', false));
        $this->actingAs($user, 'sanctum')->patchJson('/api/v1/account/profile', ['email' => 'New@example.test', 'current_password' => 'x'])->assertOk();
        $this->patchJson('/api/v1/account/profile', ['phone' => '012 345 678'])->assertOk(); // nothing Firebase has to know

        $director = $this->linked(['role' => 'school_director']);
        $this->firebase->shouldReceive('deleteUser')->with($user->firebase_uid)->once()->andThrow(new UserNotFound('already gone'));
        $this->actingAs($director, 'sanctum')->deleteJson("/api/v1/students/{$user->id}")->assertOk();
        $this->assertModelMissing($user);
    }

    public function test_firebase_emails_the_reset_link_but_not_endlessly(): void
    {
        Notification::fake();
        $user = $this->linked();
        $this->firebase->shouldReceive('sendPasswordResetLink')->with($user->email)->times(3);
        foreach (range(1, 5) as $try) {
            $this->postJson('/api/v1/auth/forgot-password', ['email' => $user->email])->assertOk();
        }
        Notification::assertNothingSent();

        $this->turnOn(false);
        $before = User::factory()->create();
        $this->postJson('/api/v1/auth/forgot-password', ['email' => $before->email])->assertOk();
        Notification::assertSentTo($before, ResetPassword::class);
    }

    public function test_existing_accounts_are_copied_once_and_keep_working_until_then(): void
    {
        $this->turnOn(false);
        [$one, $two] = User::factory()->count(2)->create();
        $number = User::factory()->create(['email' => '12345'.User::PLACEHOLDER_DOMAIN]);
        $this->artisan('school:connect-firebase')->assertFailed();

        $this->turnOn();
        $this->postJson('/api/v1/auth/login', ['email' => $one->email, 'password' => 'password'])->assertOk();
        $this->imports([], ['error' => [['message' => 'quota']]], ['error' => [['message' => 'quota']]], []);
        $this->firebase->shouldReceive('getUserByEmail')->andThrow(new UserNotFound('x'));
        $this->artisan('school:connect-firebase', ['email' => $one->email])->expectsConfirmation('Copy 1 accounts to the Firebase project school?', 'yes')->assertSuccessful();
        $this->artisan('school:connect-firebase')->expectsConfirmation('Copy 1 accounts to the Firebase project school?', 'yes')->assertFailed();
        $this->assertNull($two->fresh()->firebase_uid);
        $this->artisan('school:connect-firebase')->expectsConfirmation('Copy 1 accounts to the Firebase project school?', 'yes')->assertSuccessful();
        $this->artisan('school:connect-firebase')->expectsOutput('Nobody is left to copy.')->assertSuccessful();
        $this->assertNotNull($two->fresh()->firebase_uid);
        $this->assertNull($number->fresh()->firebase_uid);
    }

    public function test_while_it_is_off_nothing_changes(): void
    {
        $this->turnOn(false);
        $user = User::factory()->create(['role' => 'student']);
        $this->actingAs($user, 'sanctum')->patchJson('/api/v1/account/profile', ['email' => 'new@example.test', 'current_password' => 'password'])->assertOk();
        $user->delete();
        $this->assertSame([], $this->imports);
    }
}
