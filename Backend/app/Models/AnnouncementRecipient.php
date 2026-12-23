<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AnnouncementRecipient extends Model
{
    public $timestamps = false;

    protected $fillable = ['announcement_id', 'user_id', 'delivered_at', 'read_at'];

    protected $casts = ['delivered_at' => 'datetime', 'read_at' => 'datetime'];
}
