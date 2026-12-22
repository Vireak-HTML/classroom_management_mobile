<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SchoolSetting extends Model
{
    protected $fillable = ['key', 'value'];

    protected $casts = [
        'value' => 'array',
    ];

    /** Minutes without activity before the portal signs someone out; 0 means never. */
    public static function autoSignOutMinutes(): int
    {
        return (int) (static::where('key', 'security')->first()?->value['auto_sign_out_minutes'] ?? 0);
    }
}
