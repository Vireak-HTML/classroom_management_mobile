<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AttendanceRecord extends Model
{
    protected $fillable = ['school_class_id', 'student_id', 'marked_by', 'attendance_date', 'status', 'note'];

    protected $casts = ['attendance_date' => 'date'];

    public function schoolClass()
    {
        return $this->belongsTo(SchoolClass::class);
    }

    public function student()
    {
        return $this->belongsTo(User::class, 'student_id');
    }
}
