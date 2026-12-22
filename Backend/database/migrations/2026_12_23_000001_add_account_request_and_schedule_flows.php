<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Same shape as password_reset_tokens, but invite links live for days instead of an hour
        Schema::create('invite_tokens', function (Blueprint $table) {
            $table->string('email')->primary();
            $table->string('token');
            $table->timestamp('created_at')->nullable();
        });

        Schema::table('users', function (Blueprint $table) {
            $table->timestamp('invited_at')->nullable();
        });

        Schema::table('approvals', function (Blueprint $table) {
            $table->text('requester_reply')->nullable();
            // Set once an approved hire or class request has been acted on
            $table->timestamp('fulfilled_at')->nullable();
        });

        Schema::table('assignments', function (Blueprint $table) {
            $table->timestamp('due_reminder_sent_at')->nullable();
        });

        Schema::table('report_schedules', function (Blueprint $table) {
            $table->timestamp('next_run_at')->nullable()->index();
            $table->timestamp('last_sent_at')->nullable();
        });

        // One row per daily job and day, so a job never runs twice for the same day
        Schema::create('job_runs', function (Blueprint $table) {
            $table->id();
            $table->string('job', 60);
            $table->date('ran_for');
            $table->timestamp('created_at')->nullable();
            $table->unique(['job', 'ran_for']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('job_runs');
        Schema::table('report_schedules', function (Blueprint $table) {
            $table->dropIndex(['next_run_at']);
            $table->dropColumn(['next_run_at', 'last_sent_at']);
        });
        Schema::table('assignments', fn (Blueprint $table) => $table->dropColumn('due_reminder_sent_at'));
        Schema::table('approvals', fn (Blueprint $table) => $table->dropColumn(['requester_reply', 'fulfilled_at']));
        Schema::table('users', fn (Blueprint $table) => $table->dropColumn('invited_at'));
        Schema::dropIfExists('invite_tokens');
    }
};
