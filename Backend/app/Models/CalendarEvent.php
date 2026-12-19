<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CalendarEvent extends Model
{
    protected $fillable = [
        'user_id', 'school_class_id', 'title', 'type', 'event_date',
        'starts_at', 'ends_at', 'repeat_rule', 'remind_minutes_before',
    ];

    protected $casts = ['event_date' => 'date'];
}
