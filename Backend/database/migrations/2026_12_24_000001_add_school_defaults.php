<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * What the app needs before anyone has entered anything: the permission list and the first settings.
 * The school changes them in the portal, so rows that already exist stay as they are.
 */
return new class extends Migration
{
    /** Key, label, whether Branch Managers have it, and their scope. */
    private const PERMISSIONS = [
        ['view_school_dashboard', 'View school-wide dashboard', false, 'none'],
        ['view_branch_dashboard', 'View branch dashboard', true, 'own_branch'],
        ['create_edit_branches', 'Create and edit branches', false, 'none'],
        ['manage_teachers_staff', 'Manage teachers and staff', true, 'own_branch'],
        ['hire_new_teachers', 'Hire new teachers', false, 'none'],
        ['manage_students_enrollment', 'Manage students and enrollment', true, 'own_branch'],
        ['create_classes_schedules', 'Create classes and schedules', true, 'own_branch'],
        ['approve_reject_requests', 'Approve or reject requests', false, 'none'],
        ['view_finance', 'View finance', true, 'view_only'],
        ['edit_fee_structure', 'Edit fee structure', false, 'none'],
        ['send_announcements', 'Send announcements', true, 'own_branch'],
        ['export_reports', 'Export reports', false, 'none'],
        ['manage_roles_permissions', 'Manage roles and permissions', false, 'none'],
    ];

    private const SETTINGS = [
        'grade_levels' => ['Grade 7', 'Grade 8', 'Grade 9', 'Grade 10', 'Grade 11', 'Grade 12'],
        'grading_scale' => [
            ['grade' => 'A', 'min' => 90, 'max' => 100, 'meaning' => 'Excellent'],
            ['grade' => 'B', 'min' => 80, 'max' => 89, 'meaning' => 'Good'],
            ['grade' => 'C', 'min' => 70, 'max' => 79, 'meaning' => 'Satisfactory'],
            ['grade' => 'D', 'min' => 60, 'max' => 69, 'meaning' => 'Needs improvement'],
            ['grade' => 'F', 'min' => 0, 'max' => 59, 'meaning' => 'Failing'],
        ],
        'security' => ['require_two_factor_for_branch_managers' => true, 'auto_sign_out_minutes' => 30],
    ];

    public function up(): void
    {
        $times = ['created_at' => now(), 'updated_at' => now()];

        foreach (self::PERMISSIONS as [$key, $label, $allowed, $scope]) {
            DB::table('role_permissions')->insertOrIgnore([
                'permission_key' => $key,
                'label' => $label,
                'director_allowed' => true,
                'director_scope' => 'all_branches',
                'branch_manager_allowed' => $allowed,
                'branch_manager_scope' => $scope,
                ...$times,
            ]);
        }

        foreach (self::SETTINGS as $key => $value) {
            DB::table('school_settings')->insertOrIgnore(['key' => $key, 'value' => json_encode($value), ...$times]);
        }
    }

    public function down(): void
    {
        // The school may have changed these rows, so a rollback keeps them.
    }
};
