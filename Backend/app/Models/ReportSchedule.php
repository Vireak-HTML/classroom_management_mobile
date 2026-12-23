<?php

namespace App\Models;

use App\Support\SchoolTime;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

class ReportSchedule extends Model
{
    protected $fillable = ['report_type', 'branch_id', 'created_by', 'frequency', 'day', 'time', 'recipient_email'];

    protected $casts = ['next_run_at' => 'datetime', 'last_sent_at' => 'datetime'];

    /**
     * The next time this report is due, by the school's clock. Monthly reports go out on the first
     * chosen weekday of the month, and term reports on the first one after a term ends. Null means
     * no term with an end date is coming up yet.
     */
    public function nextRunAfter(CarbonInterface $moment): ?Carbon
    {
        $after = SchoolTime::local($moment);
        $firstFrom = fn (string $date) => Carbon::parse($date.' '.$this->time, SchoolTime::zone())
            ->modify('-1 day')->modify('next '.$this->day)->setTimeFromTimeString($this->time);

        if ($this->frequency === 'weekly') {
            $next = $firstFrom($after->toDateString());

            return ($next->gt($after) ? $next : $next->addWeek())->utc();
        }

        $starts = $this->frequency === 'monthly'
            ? [$after->copy()->startOfMonth()->toDateString(), $after->copy()->startOfMonth()->addMonth()->toDateString()]
            : Term::whereDate('ends_at', '>=', $after->copy()->subWeeks(2)->toDateString())->orderBy('ends_at')->get()
                ->map(fn (Term $term) => $term->ends_at->copy()->addDay()->toDateString())->all();

        foreach ($starts as $start) {
            $next = $firstFrom($start);
            if ($next->gt($after)) {
                return $next->utc();
            }
        }

        return null;
    }

    /** @return array{0: string, 1: string} the first and last day a report sent at $due covers */
    public function period(CarbonInterface $due): array
    {
        $day = SchoolTime::local($due);
        if ($this->frequency === 'termly' && $term = Term::whereDate('ends_at', '<', $day->toDateString())->latest('ends_at')->first()) {
            return [$term->starts_at->toDateString(), $term->ends_at->toDateString()];
        }
        if ($this->frequency === 'monthly') {
            $month = $day->copy()->startOfMonth()->subMonth();

            return [$month->toDateString(), $month->copy()->endOfMonth()->toDateString()];
        }

        return [$day->copy()->subWeek()->toDateString(), $day->copy()->subDay()->toDateString()];
    }

    public function creator()
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function branch()
    {
        return $this->belongsTo(Branch::class);
    }
}
