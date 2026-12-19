<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('academic_years', function (Blueprint $table) {
            $table->id();
            $table->string('label'); // e.g. "2026 to 2027"
            $table->boolean('is_current')->default(false);
            $table->timestamps();
        });

        Schema::create('terms', function (Blueprint $table) {
            $table->id();
            $table->foreignId('academic_year_id')->constrained('academic_years')->cascadeOnDelete();
            $table->string('name'); // e.g. "Term 1"
            $table->date('starts_at');
            $table->date('ends_at');
            $table->enum('status', ['active', 'upcoming', 'completed'])->default('upcoming');
            $table->timestamps();
        });

        Schema::create('school_settings', function (Blueprint $table) {
            $table->id();
            $table->string('key')->unique();
            $table->json('value');
            $table->timestamps();
        });

        Schema::create('role_permissions', function (Blueprint $table) {
            $table->id();
            $table->string('permission_key')->unique();
            $table->string('label');
            $table->boolean('director_allowed')->default(true);
            $table->string('director_scope')->default('all_branches');
            $table->boolean('branch_manager_allowed')->default(false);
            $table->string('branch_manager_scope')->default('own_branch'); // own_branch, view_only, none
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('role_permissions');
        Schema::dropIfExists('school_settings');
        Schema::dropIfExists('terms');
        Schema::dropIfExists('academic_years');
    }
};
