<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class RolePermission extends Model
{
    protected $fillable = [
        'permission_key', 'label', 'director_allowed', 'director_scope',
        'branch_manager_allowed', 'branch_manager_scope',
    ];

    protected $casts = ['director_allowed' => 'boolean', 'branch_manager_allowed' => 'boolean'];
}
