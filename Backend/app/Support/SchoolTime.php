<?php

namespace App\Support;

use Carbon\CarbonInterface;
use Illuminate\Support\Carbon;

/**
 * The server and database keep time in UTC. "Today", "this week" and any time shown as
 * text must follow the school's own clock instead.
 */
class SchoolTime
{
    public static function zone(): string
    {
        return config('app.school_timezone');
    }

    public static function now(): Carbon
    {
        return now(self::zone());
    }

    /** Today's date at the school, as "Y-m-d". */
    public static function today(): string
    {
        return self::now()->toDateString();
    }

    public static function local(CarbonInterface $moment): CarbonInterface
    {
        return $moment->copy()->setTimezone(self::zone());
    }

    /** The start of a school day as a UTC moment, for comparing with stored timestamps. */
    public static function startOf(string $date): Carbon
    {
        return Carbon::parse($date, self::zone())->startOfDay()->utc();
    }

    public static function endOf(string $date): Carbon
    {
        return Carbon::parse($date, self::zone())->endOfDay()->utc();
    }
}
