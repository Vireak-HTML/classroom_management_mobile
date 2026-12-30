<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Branch Managers who manage the teachers and staff of their branch now also add them, without a request
 * to the Director. The Director can still switch "Hire new teachers" off, for everyone or for one branch.
 */
return new class extends Migration
{
    public function up(): void
    {
        $staff = ['permission_key' => 'manage_teachers_staff'];
        if (! DB::table('role_permissions')->where($staff)->where(['branch_manager_allowed' => true, 'branch_manager_scope' => 'own_branch'])->exists()) {
            return; // the Director took this away from managers
        }

        // Also for single branches, such as the ones with "Limited Access"
        foreach (DB::table('branch_permissions')->where($staff)->where('allowed', false)->pluck('branch_id') as $branchId) {
            DB::table('branch_permissions')->insertOrIgnore([
                'branch_id' => $branchId, 'permission_key' => 'hire_new_teachers', 'allowed' => false, 'created_at' => now(), 'updated_at' => now(),
            ]);
        }

        DB::table('role_permissions')->where('permission_key', 'hire_new_teachers')
            ->update(['branch_manager_allowed' => true, 'branch_manager_scope' => 'own_branch', 'updated_at' => now()]);
    }

    public function down(): void
    {
        // The school may have changed these rows, so a rollback keeps them.
    }
};
