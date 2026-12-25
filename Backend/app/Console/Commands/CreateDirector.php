<?php

namespace App\Console\Commands;

use App\Models\User;
use App\Support\NewPassword;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

/** For the first account of a new school. The Director adds everything and everyone else in the portal. */
class CreateDirector extends Command
{
    protected $signature = 'school:create-director {email}';

    protected $description = 'Create a School Director account';

    public function handle(): int
    {
        $data = [
            'email' => Str::lower(trim($this->argument('email'))), // sign-in compares lowercase addresses
            'name' => trim((string) $this->ask('Full name')),
            'password' => (string) $this->secret('Password (at least 8 characters)'),
            'password_confirmation' => (string) $this->secret('The same password again'),
        ];
        $validator = Validator::make($data, [
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'name' => ['required', 'string', 'max:255'],
            'password' => [...NewPassword::rules(), 'confirmed'],
        ]);
        if ($validator->fails()) {
            foreach ($validator->errors()->all() as $message) {
                $this->error($message);
            }

            return self::FAILURE;
        }

        User::create([...$validator->safe()->only(['email', 'name', 'password']), 'role' => 'school_director']);
        $this->info("{$data['name']} can now sign in on the portal with {$data['email']}.");

        return self::SUCCESS;
    }
}
