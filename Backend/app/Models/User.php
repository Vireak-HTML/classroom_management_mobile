<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = [
        'branch_id',
        'name',
        'first_name',
        'last_name',
        'email',
        'password',
        'role',
        'student_code',
        'phone',
        'subject',
        'grade_level',
        'guardian_email',
        'guardian_phone',
        'start_date',
        'avatar_url',
        'two_factor_enabled',
        'two_factor_method',
        'appearance',
        'text_scale',
        'language',
        'notification_preferences',
    ];

    protected $hidden = [
        'password',
        'remember_token',
        'two_factor_secret',
        'two_factor_recovery_codes',
    ];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'start_date' => 'date',
            'two_factor_enabled' => 'boolean',
            'two_factor_confirmed_at' => 'datetime',
            'text_scale' => 'decimal:2',
            'notification_preferences' => 'array',
        ];
    }

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }

    public function teachingClasses()
    {
        return $this->hasMany(SchoolClass::class, 'teacher_id');
    }

    public function enrolledClasses()
    {
        return $this->belongsToMany(SchoolClass::class, 'class_enrollments', 'student_id', 'school_class_id');
    }

    public function submissions()
    {
        return $this->hasMany(Submission::class, 'student_id');
    }

    public function attendanceRecords()
    {
        return $this->hasMany(AttendanceRecord::class, 'student_id');
    }

    /** Leave requests filed about this staff member. */
    public function leaveRequests()
    {
        return $this->hasMany(Approval::class, 'staff_id')->where('type', 'leave');
    }

    /** Adds an `on_leave` flag: an approved leave request covers today. */
    public function scopeWithOnLeave($query)
    {
        $today = now()->toDateString();

        return $query->withExists(['leaveRequests as on_leave' => fn ($q) => $q
            ->where('status', 'approved')
            ->whereDate('needed_from', '<=', $today)
            ->whereRaw('COALESCE(needed_until, needed_from) >= ?', [$today])]);
    }
}
