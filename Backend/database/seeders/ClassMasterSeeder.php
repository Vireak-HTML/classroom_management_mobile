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
use RuntimeException;

class ClassMasterSeeder extends Seeder
{
    public function run(): void
    {
        $this->createFirstDirector();

        $gradeLevels = ['Grade 7', 'Grade 8', 'Grade 9', 'Grade 10', 'Grade 11', 'Grade 12'];

        Branch::firstOrCreate(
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

    /** Everyone else is invited from the portal. Runs first, so a missing setting stops the seeder before it saves anything. */
    private function createFirstDirector(): void
    {
        if (User::where('role', 'school_director')->exists()) {
            return;
        }

        $email = Str::lower(trim((string) env('SEED_DIRECTOR_EMAIL'))); // sign-in compares lowercase addresses
        $password = (string) env('SEED_DEFAULT_PASSWORD');

        $problem = match (true) {
            ! filter_var($email, FILTER_VALIDATE_EMAIL) => 'SEED_DIRECTOR_EMAIL must be the email address of the first Director.',
            mb_strlen($password) < 8 => 'SEED_DEFAULT_PASSWORD must have at least 8 characters.',
            User::where('email', $email)->exists() => 'SEED_DIRECTOR_EMAIL already belongs to another account.',
            default => null,
        };
        if ($problem) {
            throw new RuntimeException("{$problem} Correct it in Backend/.env and run the seeder again. Nothing was saved.");
        }

        User::create([
            'name' => 'School Director',
            'email' => $email,
            'password' => $password,
            'role' => 'school_director',
        ]);
    }
}
