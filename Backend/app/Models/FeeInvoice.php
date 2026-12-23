<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class FeeInvoice extends Model
{
    protected $fillable = ['branch_id', 'student_id', 'title', 'amount', 'paid_amount', 'due_date', 'status', 'paid_at'];

    protected $casts = [
        'amount' => 'float',
        'paid_amount' => 'float',
        'due_date' => 'date',
        'paid_at' => 'datetime',
    ];

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }

    public function payments()
    {
        return $this->hasMany(FeePayment::class);
    }

    public function student()
    {
        return $this->belongsTo(User::class, 'student_id');
    }
}
