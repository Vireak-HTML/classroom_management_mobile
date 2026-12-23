<?php

namespace App\Console\Commands;

use App\Models\Announcement;
use App\Models\Assignment;
use App\Models\Branch;
use App\Models\FeeInvoice;
use App\Models\Report;
use App\Models\ReportSchedule;
use App\Models\User;
use App\Notifications\PortalEmail;
use App\Services\AnnouncementSender;
use App\Services\BranchPermissions;
use App\Services\Notifier;
use App\Services\ReportBuilder;
use App\Services\SchoolMetrics;
use App\Support\Csv;
use App\Support\SchoolTime;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;
use Throwable;

/**
 * Runs every minute and sends whatever is due. It looks for work that is overdue rather than
 * expecting an exact minute, so nothing is lost when the server was asleep at the planned time.
 */
class SendDueWork extends Command
{
    /** School time from which the end-of-day messages go out */
    private const EVENING = '17:00';

    protected $signature = 'school:send-due';

    protected $description = 'Send scheduled announcements, scheduled reports, reminders and daily alerts that are due';

    public function __construct(
        private Notifier $notifier,
        private AnnouncementSender $announcements,
        private ReportBuilder $reports,
        private SchoolMetrics $metrics,
        private BranchPermissions $permissions,
    ) {
        parent::__construct();
    }

    public function handle(): int
    {
        $failed = false;
        foreach (['sendAnnouncements', 'sendReports', 'remindDueAssignments', 'runDaily'] as $job) {
            try {
                $this->$job();
            } catch (Throwable $e) {
                report($e); // one failing job must not stop the others
                $this->error("$job: {$e->getMessage()}");
                $failed = true;
            }
        }

        return $failed ? self::FAILURE : self::SUCCESS;
    }

    private function sendAnnouncements(): void
    {
        foreach (Announcement::where('status', 'scheduled')->where('scheduled_at', '<=', now())->get() as $announcement) {
            // Only the run that changes the status delivers it, so it cannot be sent twice.
            $claimed = Announcement::whereKey($announcement->id)->where('status', 'scheduled')->update(['status' => 'sent', 'sent_at' => now()]);
            if ($claimed) {
                $this->announcements->deliver($announcement->refresh());
            }
        }
    }

    private function sendReports(): void
    {
        foreach (ReportSchedule::with('creator')->where('next_run_at', '<=', now())->get() as $schedule) {
            $due = $schedule->next_run_at;
            $claimed = ReportSchedule::whereKey($schedule->id)->where('next_run_at', $due)->update(['next_run_at' => $schedule->nextRunAfter(now())]);
            // The person may have lost the permission since they set this up.
            if (! $claimed || ! $this->maySend($schedule)) {
                continue;
            }

            [$from, $to] = $schedule->period($due);
            $report = Report::create([
                'type' => $schedule->report_type,
                'title' => ReportBuilder::TITLES[$schedule->report_type],
                'branch_id' => $schedule->branch_id,
                'created_by' => $schedule->created_by,
                'from_date' => $from,
                'to_date' => $to,
                'data' => $this->reports->build($schedule->report_type, $schedule->branch_id, $from, $to),
            ]);
            $sent = $this->notifier->email(Notification::route('mail', $schedule->recipient_email), new PortalEmail(
                "{$report->title}, {$from} to {$to}",
                ['Your scheduled report is attached. You can also see it on the Reports page.'],
                'Open reports', '/director/reports',
                ['name' => $report->fileName(), 'content' => Csv::content($report->data['columns'], $report->data['rows'])],
            ));
            if ($sent) {
                $schedule->forceFill(['last_sent_at' => now()])->saveQuietly();
            }
        }
    }

    private function maySend(ReportSchedule $schedule): bool
    {
        $user = $schedule->creator;
        $sameBranch = $user->role === 'school_director' || (int) $user->branch_id === (int) $schedule->branch_id;

        return $sameBranch && $this->permissions->allows($user, 'export_reports')
            && (! in_array($schedule->report_type, ReportBuilder::FINANCE_TYPES, true) || $this->permissions->allows($user, 'view_finance', viewOnly: true));
    }

    /** Once per assignment, in the last 24 hours before it is due. */
    private function remindDueAssignments(): void
    {
        $assignments = Assignment::with('schoolClass')->where('status', 'published')
            ->whereNull('due_reminder_sent_at')->whereBetween('due_at', [now(), now()->addDay()])->get();

        foreach ($assignments as $assignment) {
            if (! Assignment::whereKey($assignment->id)->whereNull('due_reminder_sent_at')->update(['due_reminder_sent_at' => now()])) {
                continue;
            }
            $waiting = $assignment->schoolClass->students()
                ->whereNotIn('users.id', $assignment->submissions()->select('student_id'))->pluck('users.id');
            $this->notifier->send($waiting, 'assignment_reminder', "Due soon: {$assignment->title}",
                'Due '.SchoolTime::local($assignment->due_at)->format('D, M j \a\t g:i A').'.', ['assignment_id' => $assignment->id]);
        }
    }

    private function runDaily(): void
    {
        // "Every term" schedules wait here until the next term has an end date.
        foreach (ReportSchedule::where('frequency', 'termly')->whereNull('next_run_at')->get() as $schedule) {
            $schedule->forceFill(['next_run_at' => $schedule->nextRunAfter(now())])->save();
        }

        if ($this->claimToday('prune-tokens')) {
            Artisan::call('sanctum:prune-expired', ['--hours' => 24]);
        }
        if (SchoolTime::now()->format('H:i') < self::EVENING) {
            return;
        }
        if ($this->claimToday('overdue-fees')) {
            $this->alertOverdueFees();
        }
        if ($this->claimToday('attendance')) {
            $this->summarizeDay();
        }
    }

    private function claimToday(string $job): bool
    {
        return DB::table('job_runs')->insertOrIgnore(['job' => $job, 'ran_for' => SchoolTime::today(), 'created_at' => now()]) === 1;
    }

    /** Low attendance alerts and the daily summary. Skipped on days without any attendance, such as holidays. */
    private function summarizeDay(): void
    {
        $today = SchoolTime::today();
        $days = $this->metrics->attendanceByDay(null, $today, $today);
        if ($days->isEmpty()) {
            return;
        }

        $directors = User::where('role', 'school_director')->get();
        $managers = User::where('role', 'branch_manager')->whereNotNull('branch_id')->get()->groupBy('branch_id');
        $rate = fn ($rows) => $this->metrics->percent($rows->sum('total') - $rows->sum('absent'), $rows->sum('total'));

        foreach (Branch::whereIn('id', $days->pluck('branch_id')->filter())->get() as $branch) {
            $attendance = $rate($days->where('branch_id', $branch->id));
            if ($attendance < SchoolMetrics::LOW_BRANCH_ATTENDANCE) {
                $this->notifier->send($directors->concat($managers->get($branch->id, []))->pluck('id'), 'low_attendance',
                    "Low attendance: {$branch->name}", "{$attendance}% of students were in class today.", ['branch_id' => $branch->id]);
            }
        }

        $wanting = $directors->filter(fn (User $d) => $this->notifier->wants($d, 'daily_summary'));
        if ($wanting->isEmpty()) {
            return;
        }
        $overdue = $this->overdueInvoices()->count();
        $lines = [
            "Attendance today: {$rate($days)}%",
            'Requests waiting for you: '.DB::table('approvals')->where('status', 'pending')->count(),
            "Overdue invoices: {$overdue}",
        ];
        $this->notifier->send($wanting->pluck('id'), 'daily_summary', 'Today at your school', implode("\n", $lines));
        $this->notifier->email($wanting, new PortalEmail('Today at your school', $lines));
    }

    /** Invoices that became overdue since the last time this ran. */
    private function alertOverdueFees(): void
    {
        $last = DB::table('job_runs')->where('job', 'overdue-fees')->where('ran_for', '<', SchoolTime::today())->max('ran_for');
        $new = $this->overdueInvoices()->whereDate('due_date', '>=', $last ?? SchoolTime::now()->subDay()->toDateString())->get();
        if ($new->isEmpty()) {
            return;
        }

        $message = fn ($invoices) => $invoices->count().' '.($invoices->count() === 1 ? 'invoice is' : 'invoices are').' now overdue, '
            .number_format($invoices->sum(fn ($i) => $i->amount - $i->paid_amount), 2).' in total.';
        $this->notifier->send(User::where('role', 'school_director')->pluck('id'), 'overdue_fees', 'Fees are overdue', $message($new));
        foreach ($new->groupBy('branch_id') as $branchId => $invoices) {
            $managers = User::where('role', 'branch_manager')->where('branch_id', $branchId)->get()
                ->filter(fn (User $m) => $this->permissions->allows($m, 'view_finance', viewOnly: true));
            $this->notifier->send($managers->pluck('id'), 'overdue_fees', 'Fees are overdue', $message($invoices), ['branch_id' => $branchId]);
        }
    }

    private function overdueInvoices()
    {
        return FeeInvoice::whereDate('due_date', '<', SchoolTime::today())->whereColumn('paid_amount', '<', 'amount');
    }
}
