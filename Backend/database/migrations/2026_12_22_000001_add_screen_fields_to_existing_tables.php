<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Class Settings screen toggles
        Schema::table('school_classes', function (Blueprint $table) {
            $table->boolean('allow_late_submissions')->default(true);
            $table->boolean('notify_on_assignments')->default(true);
            $table->boolean('show_grades_to_students')->default(true);
        });

        // Links a leave request to the teacher it is about (staff status + leave history)
        Schema::table('approvals', function (Blueprint $table) {
            $table->foreignId('staff_id')->nullable()->constrained('users')->nullOnDelete();
            $table->date('needed_until')->nullable();
        });

        // Set for class group chats, null for direct messages
        Schema::table('conversations', function (Blueprint $table) {
            $table->foreignId('school_class_id')->nullable()->constrained('school_classes')->cascadeOnDelete();
        });

        // "Was this helpful?" on help articles
        Schema::table('help_articles', function (Blueprint $table) {
            $table->unsignedInteger('helpful_count')->default(0);
            $table->unsignedInteger('not_helpful_count')->default(0);
        });

        // Already-seeded databases need the new permission; fresh ones get it from the seeder.
        if (DB::table('role_permissions')->exists()) {
            DB::table('role_permissions')->insertOrIgnore([
                'permission_key' => 'export_reports',
                'label' => 'Export reports',
                'director_allowed' => true,
                'director_scope' => 'all_branches',
                'branch_manager_allowed' => false,
                'branch_manager_scope' => 'none',
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        }
    }

    public function down(): void
    {
        DB::table('role_permissions')->where('permission_key', 'export_reports')->delete();

        Schema::table('help_articles', fn (Blueprint $table) => $table->dropColumn(['helpful_count', 'not_helpful_count']));
        Schema::table('conversations', fn (Blueprint $table) => $table->dropConstrainedForeignId('school_class_id'));
        Schema::table('approvals', function (Blueprint $table) {
            $table->dropConstrainedForeignId('staff_id');
            $table->dropColumn('needed_until');
        });
        Schema::table('school_classes', fn (Blueprint $table) => $table->dropColumn([
            'allow_late_submissions', 'notify_on_assignments', 'show_grades_to_students',
        ]));
    }
};
