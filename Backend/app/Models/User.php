<?php

namespace App\Models;

use App\Services\FirebaseAccounts;
use App\Support\FileLink;
use App\Support\SchoolTime;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Validation\Rule;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    /** For students without an email. ".invalid" can never belong to anyone, so nothing sent there leaks. */
    public const PLACEHOLDER_DOMAIN = '@students.classmaster.invalid';

    /** What a teacher sees of a student. Contact and guardian details stay with the school. */
    public const IN_CLASS = ['users.id', 'users.name', 'users.avatar_url', 'users.student_code', 'users.grade_level'];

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
        'firebase_uid',
    ];

    protected function casts(): array
    {
        return [
            'avatar_url' => FileLink::class,
            'email_verified_at' => 'datetime',
            'invited_at' => 'datetime',
            'password' => 'hashed',
            'start_date' => 'date',
            'two_factor_enabled' => 'boolean',
            'two_factor_secret' => 'encrypted',
            'two_factor_recovery_codes' => 'array',
            'two_factor_confirmed_at' => 'datetime',
            'text_scale' => 'decimal:2',
            'notification_preferences' => 'array',
        ];
    }

    /** Firebase knows everyone with an email address, so it has to hear about new people, new addresses and people who leave. */
    protected static function booted(): void
    {
        static::saving(fn (User $user) => app(FirebaseAccounts::class)->follow($user));
        static::deleting(fn (User $user) => app(FirebaseAccounts::class)->remove($user));
    }

    /** The rules for an email address that someone signs in with. */
    public static function emailRules(?self $user = null): array
    {
        return ['email', 'max:255', 'doesnt_end_with:'.self::PLACEHOLDER_DOMAIN, Rule::unique('users', 'email')->ignore($user?->id)];
    }

    public static function newStudentCode(): string
    {
        do {
            $code = (string) random_int(10000, 99999);
        } while (static::where('student_code', $code)->exists());

        return $code;
    }

    /** Directors and managers use the web portal, everyone else the mobile app. */
    public function usesPortal(): bool
    {
        return in_array($this->role, ['school_director', 'branch_manager'], true);
    }

    /** The mobile app can't ask for a code, so someone who became a teacher signs in without one. */
    public function needsTwoStepCode(): bool
    {
        return $this->two_factor_enabled && $this->usesPortal();
    }

    public function isTwoStepRequired(): bool
    {
        return $this->role === 'branch_manager' && SchoolSetting::requiresTwoStepForManagers();
    }

    public function mustSetUpTwoStep(): bool
    {
        return ! $this->two_factor_enabled && $this->isTwoStepRequired();
    }

    public function hasPlaceholderEmail(): bool
    {
        return str_ends_with($this->email, self::PLACEHOLDER_DOMAIN);
    }

    /** What this person types on the sign-in screen. */
    public function signInName(): string
    {
        return $this->hasPlaceholderEmail() ? $this->student_code : $this->email;
    }

    /** Students without an email are reached through their guardian; null means no email can be sent. */
    public function routeNotificationForMail(): ?string
    {
        return $this->hasPlaceholderEmail() ? $this->guardian_email : $this->email;
    }

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }

    public function teachingClasses()
    {
        return $this->hasMany(SchoolClass::class, 'teacher_id');
    }

    public function enrolledClasses()
    {
        return $this->belongsToMany(SchoolClass::class, 'class_enrollments', 'student_id', 'school_class_id');
    }

    public function submissions()
    {
        return $this->hasMany(Submission::class, 'student_id');
    }

    public function conversations(): BelongsToMany
    {
        return $this->belongsToMany(Conversation::class, 'conversation_participants')->withPivot('id', 'last_read_at');
    }

    public function conversationParticipants(): HasMany
    {
        return $this->hasMany(ConversationParticipant::class);
    }

    public function sentMessages(): HasMany
    {
        return $this->hasMany(Message::class, 'sender_id');
    }

    public function attendanceRecords()
    {
        return $this->hasMany(AttendanceRecord::class, 'student_id');
    }

    /** Leave requests filed about this staff member. */
    public function leaveRequests()
    {
        return $this->hasMany(Approval::class, 'staff_id')->where('type', 'leave');
    }

    /** Adds an `on_leave` flag: an approved leave request covers today. */
    public function scopeWithOnLeave($query)
    {
        $today = SchoolTime::today();

        return $query->withExists(['leaveRequests as on_leave' => fn ($q) => $q
            ->where('status', 'approved')
            ->whereDate('needed_from', '<=', $today)
            ->whereRaw('COALESCE(needed_until, needed_from) >= ?', [$today])]);
    }
}
