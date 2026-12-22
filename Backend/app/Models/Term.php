<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Term extends Model
{
    protected $fillable = ['academic_year_id', 'name', 'starts_at', 'ends_at', 'status'];

    protected $casts = ['starts_at' => 'date', 'ends_at' => 'date'];
}
