<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Assignment extends Model
{
    protected $fillable = [
        'school_class_id', 'created_by', 'title', 'instructions', 'points',
        'due_at', 'attachment_url', 'google_doc_url', 'allow_late_submissions',
        'notify_students', 'status',
    ];

    protected $casts = [
        'points' => 'integer',
        'due_at' => 'datetime',
        'allow_late_submissions' => 'boolean',
        'notify_students' => 'boolean',
    ];

    public function schoolClass()
    {
        return $this->belongsTo(SchoolClass::class);
    }

    public function submissions()
    {
        return $this->hasMany(Submission::class);
    }
}
