<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ReportSchedule extends Model
{
    protected $fillable = ['report_type', 'branch_id', 'created_by', 'frequency', 'day', 'time', 'recipient_email'];

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }
}
