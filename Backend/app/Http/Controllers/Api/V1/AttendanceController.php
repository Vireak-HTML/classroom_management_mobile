<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AttendanceRecord;
use App\Models\SchoolClass;
use App\Models\User;
use App\Services\Notifier;
use App\Support\SchoolTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class AttendanceController extends Controller
{
    private function authorizeAttendanceView(Request $request, SchoolClass $schoolClass): void
    {
        abort_unless($schoolClass->isVisibleTo($request->user()), 403, 'Forbidden for this class.');
    }

    public function index(Request $request, SchoolClass $schoolClass): JsonResponse
    {
        $this->authorizeAttendanceView($request, $schoolClass);

        $date = $request->validate(['date' => ['nullable', 'date_format:Y-m-d']])['date'] ?? SchoolTime::today();
        $user = $request->user();

        $records = AttendanceRecord::with(['student' => fn ($q) => $q->select(User::IN_CLASS)])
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

    public function submit(Request $request, SchoolClass $schoolClass, Notifier $notifier): JsonResponse
    {
        if ((int) $schoolClass->teacher_id !== (int) $request->user()->id) {
            return response()->json(['message' => 'Only the class teacher can submit attendance.'], 403);
        }

        $data = $request->validate([
            'attendance_date' => ['required', 'date'],
            'records' => ['required', 'array', 'between:1,500'],
            'records.*.student_id' => ['required', 'integer', 'exists:users,id'],
            'records.*.status' => ['required', 'in:present,late,absent'],
            'records.*.note' => ['nullable', 'string', 'max:255'],
        ]);

        $enrolledIds = $schoolClass->students()->pluck('users.id')->all();
        $submittedIds = array_column($data['records'], 'student_id');
        if (array_diff($submittedIds, $enrolledIds)) {
            return response()->json(['message' => 'One or more students are not enrolled in this class.'], 422);
        }

        $date = Carbon::parse($data['attendance_date'])->startOfDay();
        $absent = DB::transaction(function () use ($data, $date, $schoolClass, $request) {
            $absent = [];
            foreach ($data['records'] as $row) {
                $record = AttendanceRecord::updateOrCreate(
                    [
                        'school_class_id' => $schoolClass->id,
                        'student_id' => $row['student_id'],
                        'attendance_date' => $date,
                    ],
                    [
                        'marked_by' => $request->user()->id,
                        'status' => $row['status'],
                        'note' => $row['note'] ?? null,
                    ]
                );
                if ($row['status'] === 'absent' && ($record->wasRecentlyCreated || $record->wasChanged('status'))) {
                    $absent[] = $row['student_id'];
                }
            }

            return $absent;
        });
        $notifier->send($absent, 'attendance', "Marked absent: {$schoolClass->name}", 'On '.$date->format('M j, Y').'. Talk to your teacher if this is wrong.', ['school_class_id' => $schoolClass->id]);

        return response()->json(['message' => 'Attendance submitted successfully.']);
    }
}
