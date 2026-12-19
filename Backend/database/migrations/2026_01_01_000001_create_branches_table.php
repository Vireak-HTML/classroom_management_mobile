<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('branches', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('city');
            $table->string('address');
            $table->unsignedInteger('student_capacity')->default(500);
            $table->date('opening_date')->nullable();
            $table->json('grade_levels')->nullable(); // e.g. ["Grade 7", "Grade 8", ...]
            $table->string('manager_email')->nullable();
            $table->string('permission_preset')->default('branch_manager_default');
            $table->decimal('attendance_target', 5, 2)->default(95.00);
            $table->enum('status', ['on_track', 'watch', 'needs_attention'])->default('on_track');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('branches');
    }
};
