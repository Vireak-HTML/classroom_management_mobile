<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Message extends Model
{
    protected $fillable = ['conversation_id', 'sender_id', 'body', 'attachment_url'];

    public function sender()
    {
        return $this->belongsTo(User::class, 'sender_id');
    }
}
