<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Report;
use App\Models\ReportSchedule;
use App\Models\Term;
use App\Models\User;
use App\Services\ReportBuilder;
use App\Support\Csv;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\StreamedResponse;

/** Reports, Report Preview, Export Report and Schedule Report screens. */
class ReportController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        return response()->json(
            Report::with(['branch:id,name', 'creator:id,name,role'])
                ->when($this->ownBranch($request->user()), fn ($q, $id) => $q->where('branch_id', $id))
                ->latest()->take(50)
                ->get(['id', 'type', 'title', 'branch_id', 'created_by', 'from_date', 'to_date', 'created_at'])
        );
    }

    public function store(Request $request, ReportBuilder $builder): JsonResponse
    {
        $data = $request->validate([
            'report_type' => ['required', Rule::in(array_keys(ReportBuilder::TITLES))],
            'branch_id' => ['nullable', 'exists:branches,id'],
            'term_id' => ['nullable', 'exists:terms,id'],
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date', 'after_or_equal:from'],
        ]);

        return response()->json($this->present($this->generate($request->user(), $data, $builder)), 201);
    }

    public function show(Request $request, Report $report): JsonResponse
    {
        $this->authorizeReport($request, $report);

        return response()->json($this->present($report));
    }

    public function download(Request $request, Report $report): StreamedResponse
    {
        $this->authorizeReport($request, $report);

        return Csv::download(
            Str::slug($report->title).'-'.$report->created_at->toDateString().'.csv',
            $report->data['columns'],
            $report->data['rows'],
        );
    }

    /** One-step export used by the Export Report dialog. */
    public function export(Request $request, ReportBuilder $builder): JsonResponse
    {
        $data = $request->validate([
            'report_type' => ['required', Rule::in(array_keys(ReportBuilder::TITLES))],
            'format' => ['required', 'in:pdf,xlsx,csv'],
            'branch_id' => ['nullable', 'exists:branches,id'],
            'date_range' => ['nullable', 'string', 'max:100'],
            'term_id' => ['nullable', 'exists:terms,id'],
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date', 'after_or_equal:from'],
            'include_charts' => ['nullable', 'boolean'],
        ]);

        if ($data['format'] !== 'csv') {
            return response()->json(['message' => 'Only CSV export is available right now.'], 422);
        }

        $report = $this->generate($request->user(), $data, $builder);

        return response()->json([
            'message' => 'Report ready.',
            'report_id' => $report->id,
            'report_type' => $report->type,
            'format' => 'csv',
            'download_path' => "/v1/reports/{$report->id}/download",
        ], 201);
    }

    public function schedules(Request $request): JsonResponse
    {
        return response()->json(
            ReportSchedule::with('branch:id,name')
                ->when($this->ownBranch($request->user()), fn ($q, $id) => $q->where('branch_id', $id))
                ->latest()->get()
        );
    }

    public function storeSchedule(Request $request): JsonResponse
    {
        $data = $request->validate([
            'report_type' => ['required', Rule::in(array_keys(ReportBuilder::TITLES))],
            'branch_id' => ['nullable', 'exists:branches,id'],
            'frequency' => ['required', 'in:weekly,monthly,termly'],
            'day' => ['required', 'in:Monday,Tuesday,Wednesday,Thursday,Friday'],
            'time' => ['required', 'date_format:H:i'],
            'recipient_email' => ['required', 'email', 'max:255'],
        ]);

        $schedule = ReportSchedule::create([
            ...$data,
            'branch_id' => $this->ownBranch($request->user()) ?? $data['branch_id'] ?? null,
            'created_by' => $request->user()->id,
        ]);

        return response()->json($schedule->load('branch:id,name'), 201);
    }

    public function destroySchedule(Request $request, ReportSchedule $schedule): JsonResponse
    {
        $branchId = $this->ownBranch($request->user());
        abort_if($branchId && (int) $schedule->branch_id !== $branchId, 403, 'Forbidden for this schedule.');
        $schedule->delete();

        return response()->json(['message' => 'Schedule removed.']);
    }

    private function generate(User $user, array $data, ReportBuilder $builder): Report
    {
        $branchId = $this->ownBranch($user) ?? $data['branch_id'] ?? null;
        $term = isset($data['term_id']) ? Term::find($data['term_id']) : null;
        $from = $data['from'] ?? $term?->starts_at?->toDateString();
        $to = $data['to'] ?? $term?->ends_at?->toDateString();

        return Report::create([
            'type' => $data['report_type'],
            'title' => ReportBuilder::TITLES[$data['report_type']].($term ? ", {$term->name}" : ''),
            'branch_id' => $branchId,
            'created_by' => $user->id,
            'from_date' => $from,
            'to_date' => $to,
            'data' => $builder->build($data['report_type'], $branchId, $from, $to),
        ]);
    }

    private function present(Report $report): Report
    {
        return $report->load(['branch:id,name', 'creator:id,name,role']);
    }

    private function authorizeReport(Request $request, Report $report): void
    {
        $branchId = $this->ownBranch($request->user());
        abort_if($branchId && (int) $report->branch_id !== $branchId, 403, 'Forbidden for this report.');
    }

    /** The branch a Branch Manager is limited to; null for the Director. */
    private function ownBranch(User $user): ?int
    {
        return $user->role === 'branch_manager' ? (int) $user->branch_id : null;
    }
}
