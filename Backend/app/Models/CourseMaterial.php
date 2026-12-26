<?php

namespace App\Models;

use App\Support\FileLink;
use Illuminate\Database\Eloquent\Model;

class CourseMaterial extends Model
{
    protected $fillable = ['school_class_id', 'unit_name', 'title', 'description', 'type', 'file_url'];

    protected $casts = ['file_url' => FileLink::class];

    public function schoolClass()
    {
        return $this->belongsTo(SchoolClass::class);
    }
}
