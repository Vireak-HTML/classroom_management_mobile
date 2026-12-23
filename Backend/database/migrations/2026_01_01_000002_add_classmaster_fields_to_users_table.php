<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Laravel's default migration already creates `users`, so this one only adds columns.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->foreignId('branch_id')->nullable()->constrained('branches')->nullOnDelete();
            $table->string('first_name')->nullable();
            $table->string('last_name')->nullable();
            $table->enum('role', ['school_director', 'branch_manager', 'staff', 'teacher', 'student'])->default('student');
            $table->string('student_code')->nullable()->unique();
            $table->string('phone')->nullable();
            $table->string('subject')->nullable();
            $table->string('grade_level')->nullable();
            $table->string('guardian_email')->nullable();
            $table->string('guardian_phone')->nullable();
            $table->date('start_date')->nullable();
            $table->string('avatar_url')->nullable();
            $table->boolean('two_factor_enabled')->default(false);
            $table->string('two_factor_method')->nullable(); // authenticator, sms, email, backup_codes
            $table->string('appearance')->default('light'); // light, dark, system
            $table->decimal('text_scale', 3, 2)->default(0.50);
            $table->string('language')->default('en');
            $table->json('notification_preferences')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropConstrainedForeignId('branch_id');
            $table->dropUnique(['student_code']);
            $table->dropColumn([
                'first_name', 'last_name', 'role', 'student_code', 'phone', 'subject', 'grade_level',
                'guardian_email', 'guardian_phone', 'start_date', 'avatar_url',
                'two_factor_enabled', 'two_factor_method', 'appearance', 'text_scale', 'language',
                'notification_preferences',
            ]);
        });
    }
};
