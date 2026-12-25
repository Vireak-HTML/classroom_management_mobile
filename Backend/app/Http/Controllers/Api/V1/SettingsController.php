<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AcademicYear;
use App\Models\SchoolSetting;
use App\Models\Term;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class SettingsController extends Controller
{
    public function academicYears(): JsonResponse
    {
        return response()->json(AcademicYear::with('terms')->get());
    }

    public function storeAcademicYear(Request $request): JsonResponse
    {
        $data = $request->validate([
            'label' => ['required', 'string', 'max:50', 'unique:academic_years,label'],
            'is_current' => ['sometimes', 'boolean'],
        ]);

        return response()->json($this->saveYear(new AcademicYear, $data), 201);
    }

    public function updateAcademicYear(Request $request, AcademicYear $academicYear): JsonResponse
    {
        $data = $request->validate([
            'label' => ['sometimes', 'string', 'max:50', Rule::unique('academic_years', 'label')->ignore($academicYear->id)],
            // The current year is changed by picking another one, not by clearing this.
            'is_current' => ['sometimes', 'accepted'],
        ]);

        return response()->json($this->saveYear($academicYear, $data));
    }

    /** Keeps exactly one year marked as current. */
    private function saveYear(AcademicYear $year, array $data): AcademicYear
    {
        return DB::transaction(function () use ($year, $data) {
            $year->fill($data)->save();
            if ($data['is_current'] ?? false) {
                AcademicYear::whereKeyNot($year->id)->update(['is_current' => false]);
            }

            return $year->refresh()->load('terms');
        });
    }

    public function updateTerm(Request $request, Term $term): JsonResponse
    {
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:100'],
            'starts_at' => ['sometimes', 'date'],
            'ends_at' => ['sometimes', 'date'],
            'status' => ['sometimes', 'in:active,upcoming,completed'],
        ]);

        $term->fill($data);
        if ($term->ends_at->lte($term->starts_at)) {
            return response()->json(['message' => 'The term must end after it starts.'], 422);
        }
        $term->save();

        return response()->json($term);
    }

    public function storeTerm(Request $request): JsonResponse
    {
        $data = $request->validate([
            'academic_year_id' => ['required', 'integer', 'exists:academic_years,id'],
            'name' => ['required', 'string', 'max:100'],
            'starts_at' => ['required', 'date'],
            'ends_at' => ['bail', 'required', 'string', 'date', 'after:starts_at'],
            'status' => ['required', 'in:active,upcoming,completed'],
        ]);

        return response()->json(Term::create($data), 201);
    }

    public function schoolSettings(): JsonResponse
    {
        $settings = SchoolSetting::all()->pluck('value', 'key');

        return response()->json($settings);
    }

    public function updateSchoolSettings(Request $request): JsonResponse
    {
        $data = $request->validate([
            'school_profile' => ['sometimes', 'array', 'max:20'],
            'school_profile.*' => ['nullable', 'string', 'max:500'],
            'grade_levels' => ['sometimes', 'array', 'between:1,50'],
            'grade_levels.*' => ['required', 'string', 'max:40', 'distinct'],
            'grading_scale' => ['sometimes', 'array', 'between:1,50'],
            'grading_scale.*.grade' => ['required', 'string', 'max:20', 'distinct'],
            'grading_scale.*.min' => ['required', 'numeric', 'between:0,100', 'distinct'],
            'grading_scale.*.max' => ['required', 'numeric', 'between:0,100'],
            'grading_scale.*.meaning' => ['nullable', 'string', 'max:100'],
            'security' => ['sometimes', 'array:require_two_factor_for_branch_managers,auto_sign_out_minutes'],
            'security.require_two_factor_for_branch_managers' => ['sometimes', 'boolean'],
            'security.auto_sign_out_minutes' => ['sometimes', 'integer', 'between:0,1440'],
        ]);

        foreach ($data as $key => $value) {
            $setting = SchoolSetting::firstOrNew(['key' => $key]);
            // Settings left out of the request stay as they are. A list is replaced as a whole.
            $setting->value = in_array($key, ['grade_levels', 'grading_scale'], true) ? $value : [...($setting->value ?? []), ...$value];
            $setting->save();
        }

        return response()->json(SchoolSetting::all()->pluck('value', 'key'));
    }
}
