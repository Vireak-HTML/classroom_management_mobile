<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Approval extends Model
{
    protected $fillable = [
        'branch_id', 'requested_by', 'reviewed_by', 'type', 'title',
        'position_or_subject', 'needed_from', 'needed_until', 'staff_id', 'reason', 'classes_affected',
        'amount', 'status', 'director_note', 'requester_reply', 'reviewed_at', 'fulfilled_at',
    ];

    protected $casts = [
        'needed_from' => 'date',
        'needed_until' => 'date',
        'classes_affected' => 'integer',
        'amount' => 'float',
        'reviewed_at' => 'datetime',
        'fulfilled_at' => 'datetime',
    ];

    /** An approved request of this type that has not been acted on yet, or null. */
    public static function openFor(string $type, ?int $id, int $branchId): ?self
    {
        return $id === null ? null : static::where([
            'id' => $id, 'type' => $type, 'branch_id' => $branchId, 'status' => 'approved', 'fulfilled_at' => null,
        ])->first();
    }

    /** Marks the request as used. False when someone else has just used it. */
    public function use(): bool
    {
        return static::whereKey($this->id)->whereNull('fulfilled_at')->update(['fulfilled_at' => now()]) === 1;
    }

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }

    public function requester()
    {
        return $this->belongsTo(User::class, 'requested_by');
    }

    public function staff()
    {
        return $this->belongsTo(User::class, 'staff_id');
    }

    public function reviewer()
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }
}
