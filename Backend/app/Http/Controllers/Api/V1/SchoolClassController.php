<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\CourseMaterial;
use App\Models\SchoolClass;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class SchoolClassController extends Controller
{
    private function authorizeView(Request $request, SchoolClass $schoolClass): void
    {
        abort_unless($schoolClass->isVisibleTo($request->user()), 403, 'Forbidden for this class.');
    }

    private function authorizeManage(Request $request, SchoolClass $schoolClass): void
    {
        abort_unless($schoolClass->isManagedBy($request->user()), 403, 'You do not have permission to manage this class.');
    }

    private function generateUniqueClassCode(): string
    {
        do {
            $code = strtoupper(Str::random(6));
        } while (SchoolClass::where('class_code', $code)->exists());

        return $code;
    }

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $classes = match ($user->role) {
            'teacher' => $user->teachingClasses()->with('teacher')->withCount('students')->get(),
            'student' => $user->enrolledClasses()->with('teacher:id,name,avatar_url')->withCount('students')->get(),
            'staff' => [],
            default => SchoolClass::with('teacher')
                ->when($user->role === 'branch_manager', fn ($q) => $q->where('branch_id', $user->branch_id))
                ->withCount('students')
                ->get(),
        };

        return response()->json($classes);
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'subject' => ['required', 'string', 'max:120'],
            'room' => ['nullable', 'string', 'max:80'],
            'starts_at' => ['nullable', 'string', 'max:20'],
            'ends_at' => ['nullable', 'string', 'max:20'],
            'repeat_days' => ['nullable', 'array'],
            'repeat_days.*' => ['string', 'max:10'],
            'color' => ['nullable', 'string', 'max:20'],
            'branch_id' => ['nullable', 'exists:branches,id'],
            'teacher_id' => ['nullable', 'exists:users,id'],
        ]);

        $teacherId = $user->role === 'teacher' ? $user->id : ($data['teacher_id'] ?? $user->id);
        $branchId = $user->role === 'branch_manager'
            ? $user->branch_id
            : ($data['branch_id'] ?? $user->branch_id);

        $schoolClass = SchoolClass::create([
            'name' => $data['name'],
            'subject' => $data['subject'],
            'room' => $data['room'] ?? null,
            'starts_at' => $data['starts_at'] ?? null,
            'ends_at' => $data['ends_at'] ?? null,
            'repeat_days' => $data['repeat_days'] ?? null,
            'color' => $data['color'] ?? '#0A58CA',
            'teacher_id' => $teacherId,
            'branch_id' => $branchId,
            'class_code' => $this->generateUniqueClassCode(),
        ]);

        return response()->json($schoolClass->refresh()->load('teacher'), 201);
    }

    public function show(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $this->authorizeView($request, $schoolClass);

        $user = $request->user();
        if ($user->role === 'student') {
            return response()->json($schoolClass->load([
                // Classmates and teachers: no contact or guardian details.
                'teacher:id,name,avatar_url',
                'students:users.id,name,avatar_url',
                'materials',
                'assignments' => fn ($q) => $q->where('status', 'published'),
            ]));
        }

        return response()->json($schoolClass->load(['teacher', 'students', 'materials', 'assignments']));
    }

    public function update(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $this->authorizeManage($request, $schoolClass);

        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:255'],
            'subject' => ['sometimes', 'string', 'max:120'],
            'room' => ['nullable', 'string', 'max:80'],
            'starts_at' => ['nullable', 'string', 'max:20'],
            'ends_at' => ['nullable', 'string', 'max:20'],
            'repeat_days' => ['nullable', 'array'],
            'repeat_days.*' => ['string', 'max:10'],
            'color' => ['nullable', 'string', 'max:20'],
            'is_archived' => ['sometimes', 'boolean'],
            'allow_late_submissions' => ['sometimes', 'boolean'],
            'notify_on_assignments' => ['sometimes', 'boolean'],
            'show_grades_to_students' => ['sometimes', 'boolean'],
        ]);

        $schoolClass->update($data);

        return response()->json($schoolClass);
    }

    public function destroy(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $this->authorizeManage($request, $schoolClass);
        $schoolClass->delete();

        return response()->json(['message' => 'Class deleted.']);
    }

    public function enrollStudents(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $this->authorizeManage($request, $schoolClass);

        $data = $request->validate([
            'student_ids' => ['required', 'array', 'min:1'],
            'student_ids.*' => ['integer', 'exists:users,id'],
        ]);

        $validStudentIds = User::where('role', 'student')
            ->whereIn('id', $data['student_ids'])
            ->pluck('id')
            ->all();

        if (count($validStudentIds) !== count(array_unique($data['student_ids']))) {
            return response()->json(['message' => 'All enrolled users must have the student role.'], 422);
        }

        $schoolClass->students()->syncWithoutDetaching($validStudentIds);

        return response()->json(['message' => 'Students enrolled.', 'students' => $schoolClass->students()->get()]);
    }

    public function materials(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $this->authorizeView($request, $schoolClass);

        return response()->json($schoolClass->materials()->latest()->get());
    }

    public function storeMaterial(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        if ((int) $schoolClass->teacher_id !== (int) $request->user()->id) {
            return response()->json(['message' => 'Only the class teacher can add materials.'], 403);
        }

        $data = $request->validate([
            'unit_name' => ['required', 'string', 'max:120'],
            'title' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'type' => ['required', 'in:reading,slides,video,handout,syllabus'],
            'file_url' => ['required', 'string', 'max:500'],
        ]);

        $material = CourseMaterial::create([...$data, 'school_class_id' => $schoolClass->id]);

        return response()->json($material, 201);
    }
}
