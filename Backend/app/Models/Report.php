<?php

namespace App\Models;

use App\Support\SchoolTime;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Str;

class Report extends Model
{
    protected $fillable = ['type', 'title', 'branch_id', 'created_by', 'from_date', 'to_date', 'data'];

    protected $casts = ['from_date' => 'date', 'to_date' => 'date', 'data' => 'array'];

    public function fileName(): string
    {
        return Str::slug($this->title).'-'.SchoolTime::local($this->created_at)->toDateString().'.csv';
    }

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }

    public function creator()
    {
        return $this->belongsTo(User::class, 'created_by');
    }
}
