<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Approval extends Model
{
    protected $fillable = [
        'branch_id', 'requested_by', 'reviewed_by', 'type', 'title',
        'position_or_subject', 'needed_from', 'reason', 'classes_affected',
        'amount', 'status', 'director_note', 'reviewed_at',
    ];

    protected $casts = [
        'needed_from' => 'date',
        'classes_affected' => 'integer',
        'amount' => 'float',
        'reviewed_at' => 'datetime',
    ];

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }

    public function requester()
    {
        return $this->belongsTo(User::class, 'requested_by');
    }

    public function reviewer()
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }
}
