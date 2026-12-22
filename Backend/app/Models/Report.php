<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Report extends Model
{
    protected $fillable = ['type', 'title', 'branch_id', 'created_by', 'from_date', 'to_date', 'data'];

    protected $casts = ['from_date' => 'date', 'to_date' => 'date', 'data' => 'array'];

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }

    public function creator()
    {
        return $this->belongsTo(User::class, 'created_by');
    }
}
