<?php

namespace App\Models;

use App\Support\FileLink;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

class Assignment extends Model
{
    protected $fillable = [
        'school_class_id', 'created_by', 'title', 'instructions', 'points',
        'due_at', 'attachment_url', 'google_doc_url', 'allow_late_submissions',
        'notify_students', 'status',
    ];

    protected $casts = [
        'attachment_url' => FileLink::class,
        'points' => 'integer',
        'due_at' => 'datetime',
        'allow_late_submissions' => 'boolean',
        'notify_students' => 'boolean',
    ];

    /** Accepts any time zone and stores UTC. */
    protected function dueAt(): Attribute
    {
        return Attribute::set(fn ($value) => $value ? Carbon::parse($value)->utc()->toDateTimeString() : null);
    }

    public function schoolClass()
    {
        return $this->belongsTo(SchoolClass::class);
    }

    public function submissions()
    {
        return $this->hasMany(Submission::class);
    }
}
