<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('calendar_events', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('school_class_id')->nullable()->constrained('school_classes')->nullOnDelete();
            $table->string('title');
            $table->enum('type', ['class', 'exam', 'meeting', 'reminder', 'other'])->default('class');
            $table->date('event_date');
            $table->string('starts_at', 20)->nullable();
            $table->string('ends_at', 20)->nullable();
            $table->string('repeat_rule')->default('does_not_repeat');
            $table->unsignedInteger('remind_minutes_before')->nullable()->default(15);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('calendar_events');
    }
};
