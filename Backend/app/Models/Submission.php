<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Submission extends Model
{
    protected $fillable = [
        'assignment_id', 'student_id', 'file_url', 'google_doc_url',
        'note_to_teacher', 'status', 'score', 'feedback', 'submitted_at', 'graded_at',
    ];

    protected $casts = [
        'score' => 'float',
        'submitted_at' => 'datetime',
        'graded_at' => 'datetime',
    ];

    public function assignment()
    {
        return $this->belongsTo(Assignment::class);
    }

    public function student()
    {
        return $this->belongsTo(User::class, 'student_id');
    }
}
