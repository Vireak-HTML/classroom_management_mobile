<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

class Announcement extends Model
{
    protected $fillable = [
        'created_by', 'branch_id', 'school_class_id', 'audience',
        'title', 'message', 'status', 'scheduled_at', 'sent_at',
    ];

    protected $casts = ['scheduled_at' => 'datetime', 'sent_at' => 'datetime'];

    /** Accepts any time zone and stores UTC. */
    protected function scheduledAt(): Attribute
    {
        return Attribute::set(fn ($value) => $value ? Carbon::parse($value)->utc()->toDateTimeString() : null);
    }

    public function recipients()
    {
        return $this->hasMany(AnnouncementRecipient::class);
    }
}
