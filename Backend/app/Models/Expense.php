<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Expense extends Model
{
    protected $fillable = ['branch_id', 'category', 'description', 'amount', 'incurred_on'];

    protected $casts = ['amount' => 'float', 'incurred_on' => 'date'];

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }
}
