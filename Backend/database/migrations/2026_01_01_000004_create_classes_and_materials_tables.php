<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('school_classes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('branch_id')->nullable()->constrained('branches')->nullOnDelete();
            $table->foreignId('teacher_id')->constrained('users')->cascadeOnDelete();
            $table->string('name');
            $table->string('subject');
            $table->string('room')->nullable();
            $table->string('class_code')->unique();
            $table->string('starts_at', 20)->nullable(); // e.g. "08:30 AM"
            $table->string('ends_at', 20)->nullable();   // e.g. "10:00 AM"
            $table->json('repeat_days')->nullable();     // e.g. ["Mon", "Wed", "Fri"]
            $table->string('color', 20)->default('#0A58CA');
            $table->boolean('is_archived')->default(false);
            $table->timestamps();
        });

        Schema::create('class_enrollments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('school_class_id')->constrained('school_classes')->cascadeOnDelete();
            $table->foreignId('student_id')->constrained('users')->cascadeOnDelete();
            $table->timestamp('enrolled_at')->useCurrent();
            $table->unique(['school_class_id', 'student_id']);
        });

        Schema::create('course_materials', function (Blueprint $table) {
            $table->id();
            $table->foreignId('school_class_id')->constrained('school_classes')->cascadeOnDelete();
            $table->string('unit_name')->default('General');
            $table->string('title');
            $table->text('description')->nullable();
            $table->enum('type', ['reading', 'slides', 'video', 'handout', 'syllabus'])->default('reading');
            $table->string('file_url')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('course_materials');
        Schema::dropIfExists('class_enrollments');
        Schema::dropIfExists('school_classes');
    }
};
