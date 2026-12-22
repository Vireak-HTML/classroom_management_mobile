<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Announcement extends Model
{
    protected $fillable = [
        'created_by', 'branch_id', 'school_class_id', 'audience',
        'title', 'message', 'status', 'scheduled_at', 'sent_at',
    ];

    protected $casts = ['scheduled_at' => 'datetime', 'sent_at' => 'datetime'];

    public function recipients()
    {
        return $this->hasMany(AnnouncementRecipient::class);
    }
}
