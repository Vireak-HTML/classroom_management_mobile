<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Branch extends Model
{
    protected $fillable = [
        'name', 'city', 'address', 'student_capacity', 'opening_date',
        'grade_levels', 'manager_email', 'permission_preset', 'attendance_target', 'status',
    ];

    protected $casts = [
        'opening_date' => 'date',
        'grade_levels' => 'array',
        'student_capacity' => 'integer',
        'attendance_target' => 'float',
    ];

    public function users()
    {
        return $this->hasMany(User::class);
    }

    public function classes()
    {
        return $this->hasMany(SchoolClass::class);
    }

    public function approvals()
    {
        return $this->hasMany(Approval::class);
    }

    public function feeInvoices()
    {
        return $this->hasMany(FeeInvoice::class);
    }

    public function expenses()
    {
        return $this->hasMany(Expense::class);
    }
}
