<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SchoolClass extends Model
{
    protected $fillable = [
        'branch_id', 'teacher_id', 'name', 'subject', 'room', 'class_code',
        'starts_at', 'ends_at', 'repeat_days', 'color', 'is_archived',
        'allow_late_submissions', 'notify_on_assignments', 'show_grades_to_students',
    ];

    /** Only shown to who manages the class: anyone with the code can join. */
    protected $hidden = ['class_code'];

    protected $casts = [
        'repeat_days' => 'array',
        'is_archived' => 'boolean',
        'allow_late_submissions' => 'boolean',
        'notify_on_assignments' => 'boolean',
        'show_grades_to_students' => 'boolean',
    ];

    /**
     * Adds students, and gives anyone who signed up without a branch this class's branch.
     *
     * @return array<int, int> the ids that were not in the class yet
     */
    public function enroll(array $studentIds): array
    {
        User::whereIn('id', $studentIds)->whereNull('branch_id')->update(['branch_id' => $this->branch_id]);

        return $this->students()->syncWithoutDetaching($studentIds)['attached'];
    }

    public function isManagedBy(User $user): bool
    {
        return match ($user->role) {
            'school_director' => true,
            'branch_manager' => $user->branch_id && (int) $this->branch_id === (int) $user->branch_id,
            'teacher' => (int) $this->teacher_id === (int) $user->id,
            default => false,
        };
    }

    public function isVisibleTo(User $user): bool
    {
        return $user->role === 'student'
            ? $this->students()->where('users.id', $user->id)->exists()
            : $this->isManagedBy($user);
    }

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }

    public function teacher()
    {
        return $this->belongsTo(User::class, 'teacher_id');
    }

    public function students()
    {
        return $this->belongsToMany(User::class, 'class_enrollments', 'school_class_id', 'student_id');
    }

    public function materials()
    {
        return $this->hasMany(CourseMaterial::class);
    }

    public function assignments()
    {
        return $this->hasMany(Assignment::class);
    }

    public function studyGroups()
    {
        return $this->hasMany(StudyGroup::class);
    }

    public function attendanceRecords()
    {
        return $this->hasMany(AttendanceRecord::class);
    }
}
