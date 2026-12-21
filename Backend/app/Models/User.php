<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = [
        'branch_id',
        'name',
        'first_name',
        'last_name',
        'email',
        'password',
        'role',
        'student_code',
        'phone',
        'subject',
        'grade_level',
        'guardian_email',
        'guardian_phone',
        'start_date',
        'avatar_url',
        'two_factor_enabled',
        'two_factor_method',
        'appearance',
        'text_scale',
        'language',
        'notification_preferences',
    ];

    protected $hidden = [
        'password',
        'remember_token',
        'two_factor_secret',
        'two_factor_recovery_codes',
    ];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'start_date' => 'date',
            'two_factor_enabled' => 'boolean',
            'two_factor_confirmed_at' => 'datetime',
            'text_scale' => 'decimal:2',
            'notification_preferences' => 'array',
        ];
    }

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }
    public function submissions(): HasMany
{
    return $this->hasMany(Submission::class, 'student_id');
}

public function conversationParticipants(): HasMany
{
    return $this->hasMany(
        ConversationParticipant::class,
        'user_id'
    );
}

public function sentMessages(): HasMany
{
    return $this->hasMany(Message::class, 'sender_id');
}

public function conversations(): BelongsToMany
{
    return $this->belongsToMany(
        Conversation::class,
        'conversation_participants',
        'user_id',
        'conversation_id'
    )->withPivot('id', 'last_read_at');
}

}
