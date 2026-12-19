<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AcademicYear;
use App\Models\SchoolSetting;
use App\Models\Term;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SettingsController extends Controller
{
    public function academicYears(): JsonResponse
    {
        return response()->json(AcademicYear::with('terms')->get());
    }

    public function storeTerm(Request $request): JsonResponse
    {
        $data = $request->validate([
            'academic_year_id' => ['required', 'exists:academic_years,id'],
            'name' => ['required', 'string', 'max:100'],
            'starts_at' => ['required', 'date'],
            'ends_at' => ['required', 'date', 'after:starts_at'],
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
            'school_profile' => ['sometimes', 'array'],
            'grading_scale' => ['sometimes', 'array'],
            'security' => ['sometimes', 'array'],
        ]);

        foreach ($data as $key => $value) {
            SchoolSetting::updateOrCreate(['key' => $key], ['value' => $value]);
        }

        return response()->json(SchoolSetting::all()->pluck('value', 'key'));
    }
}
