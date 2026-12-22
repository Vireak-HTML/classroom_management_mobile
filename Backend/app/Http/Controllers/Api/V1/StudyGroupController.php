<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\SchoolClass;
use App\Models\StudyGroup;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class StudyGroupController extends Controller
{
    public function index(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        abort_unless($schoolClass->isVisibleTo($request->user()), 403, 'Forbidden for this class.');

        return response()->json($schoolClass->studyGroups()
            ->withCount('members')
            ->withExists(['members as joined' => fn ($q) => $q->where('users.id', $request->user()->id)])
            ->orderBy('name')->get());
    }

    public function store(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        abort_unless($schoolClass->isVisibleTo($request->user()), 403, 'Forbidden for this class.');

        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'meets_on' => ['nullable', 'in:Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday'],
        ]);

        $group = $schoolClass->studyGroups()->create([...$data, 'created_by' => $request->user()->id]);
        $group->members()->attach($request->user()->id);

        return response()->json([...$group->loadCount('members')->toArray(), 'joined' => true], 201);
    }

    public function join(Request $request, StudyGroup $studyGroup): JsonResponse
    {
        abort_unless($studyGroup->schoolClass->isVisibleTo($request->user()), 403, 'Forbidden for this class.');
        $studyGroup->members()->syncWithoutDetaching([$request->user()->id]);

        return response()->json(['joined' => true, 'members_count' => $studyGroup->members()->count()]);
    }

    public function leave(Request $request, StudyGroup $studyGroup): JsonResponse
    {
        $studyGroup->members()->detach($request->user()->id);

        return response()->json(['joined' => false, 'members_count' => $studyGroup->members()->count()]);
    }
}
