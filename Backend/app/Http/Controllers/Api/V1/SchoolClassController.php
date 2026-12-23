<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Approval;
use App\Models\CourseMaterial;
use App\Models\SchoolClass;
use App\Models\User;
use App\Services\BranchPermissions;
use App\Support\SchoolTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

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
            // Today's marks show on the class cards.
            'teacher' => $user->teachingClasses()->with('teacher')->withCount([
                'students',
                'attendanceRecords as marked_today_count' => fn ($q) => $q->whereDate('attendance_date', SchoolTime::today()),
                'attendanceRecords as present_today_count' => fn ($q) => $q->whereDate('attendance_date', SchoolTime::today())->where('status', '!=', 'absent'),
            ])->get(),
            'student' => $user->enrolledClasses()->with('teacher:id,name,avatar_url')->withCount('students')->get(),
            'staff' => [],
            default => SchoolClass::with('teacher')
                ->when($user->role === 'branch_manager', fn ($q) => $q->where('branch_id', $user->branch_id))
                ->withCount('students')
                ->get(),
        };

        return response()->json($classes);
    }

    /** Teachers create their own classes. A Director or manager creates one for a teacher of that branch. */
    public function store(Request $request, BranchPermissions $permissions): JsonResponse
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
            'teacher_id' => [Rule::requiredIf($user->role !== 'teacher'), Rule::exists('users', 'id')->where('role', 'teacher')],
            'approval_id' => ['nullable', 'integer'],
        ]);

        $teacher = $user->role === 'teacher' ? $user : User::find($data['teacher_id']);
        $approval = null;
        if ($user->role === 'branch_manager') {
            abort_if((int) $teacher->branch_id !== (int) $user->branch_id, 403, 'You can only create classes for teachers of your own branch.');
        }
        if ($user->role !== 'teacher') {
            $approval = Approval::openFor('class', $data['approval_id'] ?? null, (int) $teacher->branch_id);
            abort_unless($approval || $permissions->allows($user, 'create_classes_schedules'), 403, 'Send a class request first. You can create the class once the School Director approves it.');
        }
        $schoolClass = DB::transaction(function () use ($data, $teacher, $approval) {
            $approval?->update(['fulfilled_at' => now()]);

            return SchoolClass::create([
                'name' => $data['name'],
                'subject' => $data['subject'],
                'room' => $data['room'] ?? null,
                'starts_at' => $data['starts_at'] ?? null,
                'ends_at' => $data['ends_at'] ?? null,
                'repeat_days' => $data['repeat_days'] ?? null,
                'color' => $data['color'] ?? '#0A58CA',
                'teacher_id' => $teacher->id,
                'branch_id' => $teacher->branch_id,
                'class_code' => $this->generateUniqueClassCode(),
            ]);
        });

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
            ->where(fn ($q) => $q->where('branch_id', $schoolClass->branch_id)->orWhereNull('branch_id'))
            ->pluck('id')
            ->all();

        if (count($validStudentIds) !== count(array_unique($data['student_ids']))) {
            return response()->json(['message' => 'All enrolled users must be students of this branch.'], 422);
        }

        $schoolClass->enroll($validStudentIds);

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
            'file_url' => ['required', 'url:http,https', 'max:255'],
        ]);

        $material = CourseMaterial::create([...$data, 'school_class_id' => $schoolClass->id]);

        return response()->json($material, 201);
    }
    public function updateMaterial(
    Request $request,
    SchoolClass $schoolClass,
    CourseMaterial $material
): JsonResponse {
    if ((int) $schoolClass->teacher_id !== (int) $request->user()->id) {
        abort(403, 'Only the class teacher can update materials.');
    }

    abort_unless(
        (int) $material->school_class_id === (int) $schoolClass->id,
        404,
        'Material not found in this class.'
    );

    $data = $request->validate([
        'unit_name' => ['sometimes', 'required', 'string', 'max:120'],
        'title' => ['sometimes', 'required', 'string', 'max:255'],
        'description' => ['sometimes', 'nullable', 'string'],
        'type' => ['sometimes', 'required', 'in:reading,slides,video,handout,syllabus'],
        'file_url' => ['sometimes', 'required', 'string', 'max:500'],
    ]);

    $material->update($data);

    return response()->json($material->fresh());
}

public function destroyMaterial(
    Request $request,
    SchoolClass $schoolClass,
    CourseMaterial $material
): JsonResponse {
    if ((int) $schoolClass->teacher_id !== (int) $request->user()->id) {
        abort(403, 'Only the class teacher can delete materials.');
    }

    abort_unless(
        (int) $material->school_class_id === (int) $schoolClass->id,
        404,
        'Material not found in this class.'
    );

    $material->delete();

    return response()->json([
        'message' => 'Course material deleted successfully.',
    ]);
}

    public function updateMaterial(Request $request, SchoolClass $schoolClass, CourseMaterial $material): JsonResponse
    {
        $this->authorizeMaterial($request, $schoolClass, $material);

        $material->update($request->validate([
            'unit_name' => ['sometimes', 'string', 'max:120'],
            'title' => ['sometimes', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'type' => ['sometimes', 'in:reading,slides,video,handout,syllabus'],
            'file_url' => ['sometimes', 'url:http,https', 'max:255'],
        ]));

        return response()->json($material);
    }

    public function destroyMaterial(Request $request, SchoolClass $schoolClass, CourseMaterial $material): JsonResponse
    {
        $this->authorizeMaterial($request, $schoolClass, $material);
        $material->delete();

        return response()->json(['message' => 'Course material deleted.']);
    }

    private function authorizeMaterial(Request $request, SchoolClass $schoolClass, CourseMaterial $material): void
    {
        abort_unless((int) $schoolClass->teacher_id === (int) $request->user()->id, 403, 'Only the class teacher can change materials.');
        abort_unless((int) $material->school_class_id === (int) $schoolClass->id, 404, 'Material not found in this class.');
    }
}
