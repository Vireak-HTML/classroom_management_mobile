<?php

namespace Database\Seeders;

use App\Models\AcademicYear;
use App\Models\Branch;
use App\Models\RolePermission;
use App\Models\SchoolSetting;
use App\Models\Term;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class ClassMasterSeeder extends Seeder
{
    public function run(): void
    {
        $gradeLevels = ['Grade 7', 'Grade 8', 'Grade 9', 'Grade 10', 'Grade 11', 'Grade 12'];

        $ppc = Branch::firstOrCreate(
            ['name' => 'Phnom Penh Central'],
            [
                'city' => 'Phnom Penh',
                'address' => 'Street 271, Chamkar Mon',
                'student_capacity' => 900,
                'grade_levels' => $gradeLevels,
                'status' => 'on_track',
            ]
        );

        Branch::firstOrCreate(
            ['name' => 'Siem Reap'],
            [
                'city' => 'Siem Reap',
                'address' => 'Sivutha Blvd',
                'student_capacity' => 700,
                'grade_levels' => $gradeLevels,
                'status' => 'needs_attention',
            ]
        );

        Branch::firstOrCreate(
            ['name' => 'Battambang'],
            [
                'city' => 'Battambang',
                'address' => 'Street 3, Sangkat Svay Por',
                'student_capacity' => 600,
                'grade_levels' => $gradeLevels,
                'status' => 'watch',
            ]
        );

        Branch::firstOrCreate(
            ['name' => 'Sihanoukville'],
            [
                'city' => 'Sihanoukville',
                'address' => 'Ekareach Street',
                'student_capacity' => 500,
                'grade_levels' => $gradeLevels,
                'status' => 'on_track',
            ]
        );

        // The first accounts. A live site never gets the well-known development password.
        $demoPassword = env('SEED_DEFAULT_PASSWORD') ?: (app()->isProduction() ? Str::password(16, symbols: false) : 'Director@1234');
        if (app()->isProduction() && User::where('email', 'director@school.edu')->doesntExist()) {
            $this->command?->warn("Password for the first accounts (change it after signing in): {$demoPassword}");
        }

        User::firstOrCreate(
            ['email' => 'director@school.edu'],
            [
                'name' => 'School Director',
                'password' => $demoPassword,
                'role' => 'school_director',
            ]
        );

        User::firstOrCreate(
            ['email' => 'manager.ppc@school.edu'],
            [
                'branch_id' => $ppc->id,
                'name' => 'Branch Manager A',
                'password' => $demoPassword,
                'role' => 'branch_manager',
            ]
        );

        $year = AcademicYear::firstOrCreate(
            ['label' => '2026 to 2027'],
            ['is_current' => true]
        );

        Term::firstOrCreate(
            ['academic_year_id' => $year->id, 'name' => 'Term 1'],
            ['starts_at' => '2026-09-07', 'ends_at' => '2026-12-18', 'status' => 'active']
        );
        Term::firstOrCreate(
            ['academic_year_id' => $year->id, 'name' => 'Term 2'],
            ['starts_at' => '2027-01-11', 'ends_at' => '2027-03-26', 'status' => 'upcoming']
        );
        Term::firstOrCreate(
            ['academic_year_id' => $year->id, 'name' => 'Term 3'],
            ['starts_at' => '2027-04-12', 'ends_at' => '2027-06-25', 'status' => 'upcoming']
        );

        $permissions = [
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

        foreach ($permissions as [$key, $label, $bmAllowed, $bmScope]) {
            RolePermission::firstOrCreate(
                ['permission_key' => $key],
                [
                    'label' => $label,
                    'director_allowed' => true,
                    'director_scope' => 'all_branches',
                    'branch_manager_allowed' => $bmAllowed,
                    'branch_manager_scope' => $bmScope,
                ]
            );
        }

        SchoolSetting::firstOrCreate(
            ['key' => 'school_profile'],
            [
                'value' => [
                    'school_name' => 'ClassMaster School',
                    'contact_email' => 'contact@school.edu',
                    'phone' => '',
                    'address' => '',
                    'academic_year' => '2026 to 2027',
                ],
            ]
        );

        SchoolSetting::firstOrCreate(
            ['key' => 'grading_scale'],
            [
                'value' => [
                    ['grade' => 'A', 'min' => 90, 'max' => 100, 'meaning' => 'Excellent'],
                    ['grade' => 'B', 'min' => 80, 'max' => 89, 'meaning' => 'Good'],
                    ['grade' => 'C', 'min' => 70, 'max' => 79, 'meaning' => 'Satisfactory'],
                    ['grade' => 'D', 'min' => 60, 'max' => 69, 'meaning' => 'Needs improvement'],
                    ['grade' => 'F', 'min' => 0, 'max' => 59, 'meaning' => 'Failing'],
                ],
            ]
        );

        SchoolSetting::firstOrCreate(
            ['key' => 'security'],
            [
                'value' => [
                    'require_two_factor_for_branch_managers' => true,
                    'auto_sign_out_minutes' => 30,
                ],
            ]
        );
    }
}
