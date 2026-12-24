<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Collection;

class SchoolSetting extends Model
{
    protected $fillable = ['key', 'value'];

    protected $casts = [
        'value' => 'array',
    ];

    /** Minutes without activity before the portal signs someone out; 0 means never. */
    public static function autoSignOutMinutes(): int
    {
        return (int) self::security('auto_sign_out_minutes');
    }

    public static function requiresTwoStepForManagers(): bool
    {
        return (bool) self::security('require_two_factor_for_branch_managers');
    }

    /** The school's letter grades, highest first. A grade applies from its `min` up to the next one. */
    public static function gradingScale(): Collection
    {
        return collect(static::where('key', 'grading_scale')->first()?->value)->sortByDesc('min')->values();
    }

    private static function security(string $name): mixed
    {
        return static::where('key', 'security')->first()?->value[$name] ?? null;
    }
}
