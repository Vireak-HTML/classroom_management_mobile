<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class BranchPermission extends Model
{
    protected $fillable = ['branch_id', 'permission_key', 'allowed'];

    protected $casts = ['allowed' => 'boolean'];
}
