<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('attendance_records', function (Blueprint $table) {
            $table->id();
            $table->foreignId('school_class_id')->constrained('school_classes')->cascadeOnDelete();
            $table->foreignId('student_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('marked_by')->constrained('users')->cascadeOnDelete();
            $table->date('attendance_date');
            $table->enum('status', ['present', 'late', 'absent'])->default('present');
            $table->string('note')->nullable();
            $table->timestamps();

            $table->unique(['school_class_id', 'student_id', 'attendance_date'], 'attendance_unique_daily');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('attendance_records');
    }
};
