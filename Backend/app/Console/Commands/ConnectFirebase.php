<?php

namespace App\Console\Commands;

use App\Models\User;
use App\Services\FirebaseAccounts;
use Illuminate\Console\Command;
use Illuminate\Support\Str;
use Throwable;

/** For the accounts from before signing in through Firebase. Everyone keeps their password. Can run again at any time. */
class ConnectFirebase extends Command
{
    protected $signature = 'school:connect-firebase {email? : Only this person, to try it out}';

    protected $description = 'Copy the accounts that have an email address to Firebase';

    public function handle(FirebaseAccounts $firebase): int
    {
        if (! $firebase->isOn()) {
            $this->error('Set FIREBASE_SIGN_IN to true and FIREBASE_CREDENTIALS to the key of the service account first.');

            return self::FAILURE;
        }
        $people = User::whereNull('firebase_uid')
            ->when($this->argument('email'), fn ($q, $email) => $q->where('email', Str::lower(trim($email))))
            ->orderBy('id')->get()->reject(fn (User $user) => $user->hasPlaceholderEmail());
        if ($people->isEmpty()) {
            $this->info('Nobody is left to copy.');

            return self::SUCCESS;
        }
        if (! $this->confirm("Copy {$people->count()} accounts to the Firebase project ".config('firebase.projects.app.credentials.project_id').'?')) {
            return self::FAILURE;
        }

        $failed = 0;
        foreach ($people as $user) {
            try {
                $user->forceFill(['firebase_uid' => $firebase->add($user)])->save();
            } catch (Throwable $e) {
                $failed++;
                $this->error("Account {$user->id}: {$e->getMessage()}");
            }
        }
        $this->info($people->count() - $failed." accounts copied, $failed failed.");

        return $failed ? self::FAILURE : self::SUCCESS;
    }
}
