<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AttendanceRecord;
use App\Models\SchoolClass;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AttendanceController extends Controller
{
    private function authorizeAttendanceView(Request $request, SchoolClass $schoolClass): void
    {
        $user = $request->user();
        $allowed = match ($user->role) {
            'school_director' => true,
            'branch_manager' => (int) $schoolClass->branch_id === (int) $user->branch_id,
            'teacher' => (int) $schoolClass->teacher_id === (int) $user->id,
            'student' => $schoolClass->students()->where('users.id', $user->id)->exists(),
            default => false,
        };

        if (! $allowed) {
            abort(403, 'Forbidden for this class.');
        }
    }

    public function index(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $this->authorizeAttendanceView($request, $schoolClass);

        $date = $request->query('date', now()->toDateString());
        $user = $request->user();

        $records = AttendanceRecord::with('student')
            ->where('school_class_id', $schoolClass->id)
            ->whereDate('attendance_date', $date)
            ->when($user->role === 'student', fn ($q) => $q->where('student_id', $user->id))
            ->get();

        return response()->json([
            'date' => $date,
            'summary' => [
                'present' => $records->where('status', 'present')->count(),
                'late' => $records->where('status', 'late')->count(),
                'absent' => $records->where('status', 'absent')->count(),
            ],
            'records' => $records,
        ]);
    }

    public function submit(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        if ((int) $schoolClass->teacher_id !== (int) $request->user()->id) {
            return response()->json(['message' => 'Only the class teacher can submit attendance.'], 403);
        }

        $data = $request->validate([
            'attendance_date' => ['required', 'date'],
            'records' => ['required', 'array', 'min:1'],
            'records.*.student_id' => ['required', 'integer', 'exists:users,id'],
            'records.*.status' => ['required', 'in:present,late,absent'],
            'records.*.note' => ['nullable', 'string', 'max:255'],
        ]);

        $enrolledIds = $schoolClass->students()->pluck('users.id')->all();
        $submittedIds = array_column($data['records'], 'student_id');
        if (array_diff($submittedIds, $enrolledIds)) {
            return response()->json(['message' => 'One or more students are not enrolled in this class.'], 422);
        }

        DB::transaction(function () use ($data, $schoolClass, $request) {
            foreach ($data['records'] as $row) {
                AttendanceRecord::updateOrCreate(
                    [
                        'school_class_id' => $schoolClass->id,
                        'student_id' => $row['student_id'],
                        'attendance_date' => $data['attendance_date'],
                    ],
                    [
                        'marked_by' => $request->user()->id,
                        'status' => $row['status'],
                        'note' => $row['note'] ?? null,
                    ]
                );
            }
        });

        return response()->json(['message' => 'Attendance submitted successfully.']);
    }
}
