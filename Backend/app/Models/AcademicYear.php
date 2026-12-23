<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AcademicYear extends Model
{
    protected $fillable = ['label', 'is_current'];

    protected $casts = ['is_current' => 'boolean'];

    public function terms()
    {
        return $this->hasMany(Term::class);
    }
}
