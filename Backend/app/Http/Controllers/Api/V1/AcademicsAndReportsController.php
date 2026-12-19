<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Submission;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AcademicsAndReportsController extends Controller
{
    public function academics(Request $request): JsonResponse
    {
        $user = $request->user();
        $branchId = $user->role === 'branch_manager'
            ? $user->branch_id
            : $request->query('branch_id');

        $submissions = Submission::with('assignment.schoolClass.branch')
            ->whereNotNull('score')
            ->when($branchId, fn ($q) => $q->whereHas('assignment.schoolClass', fn ($c) => $c->where('branch_id', $branchId)))
            ->get()
            ->filter(fn ($s) => $s->assignment && $s->assignment->points > 0)
            ->map(function ($s) {
                $s->percent = ((float) $s->score / (float) $s->assignment->points) * 100;

                return $s;
            });

        $bySubject = $submissions
            ->groupBy(fn ($s) => $s->assignment?->schoolClass?->subject ?? 'General')
            ->map(fn ($group, $subject) => [
                'subject' => $subject,
                'average' => round((float) $group->avg('percent'), 1),
            ])
            ->values();

        $total = $submissions->count();
        if ($total === 0) {
            $distribution = ['A' => 0, 'B' => 0, 'C' => 0, 'D' => 0, 'F' => 0];
        } else {
            $distribution = [
                'A' => round(($submissions->where('percent', '>=', 90)->count() / $total) * 100),
                'B' => round(($submissions->filter(fn ($s) => $s->percent >= 80 && $s->percent < 90)->count() / $total) * 100),
                'C' => round(($submissions->filter(fn ($s) => $s->percent >= 70 && $s->percent < 80)->count() / $total) * 100),
                'D' => round(($submissions->filter(fn ($s) => $s->percent >= 60 && $s->percent < 70)->count() / $total) * 100),
                'F' => round(($submissions->where('percent', '<', 60)->count() / $total) * 100),
            ];
        }

        return response()->json([
            'average_by_subject' => $bySubject,
            'grade_distribution' => $distribution,
        ]);
    }

    public function exportReport(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'report_type' => ['required', 'in:attendance,academics,finance,overview'],
            'format' => ['required', 'in:pdf,xlsx,csv'],
            'branch_id' => ['nullable', 'exists:branches,id'],
            'date_range' => ['nullable', 'string', 'max:100'],
            'include_charts' => ['nullable', 'boolean'],
        ]);

        if ($user->role === 'branch_manager') {
            $data['branch_id'] = $user->branch_id;
        }

        return response()->json([
            'message' => 'Report export queued.',
            'report_type' => $data['report_type'],
            'format' => $data['format'],
            'date_range' => $data['date_range'] ?? null,
            'include_charts' => $data['include_charts'] ?? true,
        ]);
    }
}
