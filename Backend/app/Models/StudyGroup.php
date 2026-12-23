<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class StudyGroup extends Model
{
    protected $fillable = ['school_class_id', 'created_by', 'name', 'meets_on'];

    public function schoolClass()
    {
        return $this->belongsTo(SchoolClass::class);
    }

    public function members()
    {
        return $this->belongsToMany(User::class, 'study_group_members');
    }
}
