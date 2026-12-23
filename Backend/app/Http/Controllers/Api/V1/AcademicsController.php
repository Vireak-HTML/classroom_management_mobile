<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Branch;
use App\Services\SchoolMetrics;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AcademicsController extends Controller
{
    public function index(Request $request, SchoolMetrics $metrics): JsonResponse
    {
        $request->validate(['branch_id' => ['nullable', 'integer']]);
        $user = $request->user();
        $branchId = $user->role === 'branch_manager' ? (int) $user->branch_id : ($request->integer('branch_id') ?: null);

        $byBranch = $metrics->subjectAverages($branchId, byBranch: true)->groupBy('branch_id');

        return response()->json([
            'average_by_subject' => $metrics->subjectAverages($branchId)
                ->map(fn ($row) => ['subject' => $row->subject, 'average' => $row->average]),
            'grade_distribution' => $metrics->gradeDistribution($branchId),
            'by_branch' => Branch::when($branchId, fn ($q) => $q->where('id', $branchId))->orderBy('id')->get(['id', 'name'])
                ->map(fn (Branch $branch) => [
                    'branch_id' => $branch->id,
                    'branch' => $branch->name,
                    'subjects' => $byBranch->get($branch->id, collect())
                        ->map(fn ($row) => ['subject' => $row->subject, 'average' => $row->average])->values(),
                ]),
        ]);
    }
}
