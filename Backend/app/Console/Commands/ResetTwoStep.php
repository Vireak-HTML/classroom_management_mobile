<?php

namespace App\Console\Commands;

use App\Models\User;
use App\Services\TwoStep;
use Illuminate\Console\Command;

/** For a Director who lost both phone and backup codes. A manager is reset by the Director in the portal. */
class ResetTwoStep extends Command
{
    protected $signature = 'school:reset-two-step {email}';

    protected $description = 'Turn off two-step verification for someone who can no longer sign in';

    public function handle(TwoStep $twoStep): int
    {
        $user = User::where('email', mb_strtolower($this->argument('email')))->first();
        if (! $user) {
            $this->error('Nobody has this email address.');

            return self::FAILURE;
        }
        $twoStep->turnOff($user);
        $user->tokens()->delete();
        $this->info("Two-step verification is off for {$user->name}. They can sign in with their password.");

        return self::SUCCESS;
    }
}
