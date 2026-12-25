<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Assignment;
use App\Models\CalendarEvent;
use App\Support\SchoolTime;
use Carbon\CarbonInterface;
use Carbon\CarbonPeriod;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class CalendarEventController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        return response()->json(
            CalendarEvent::where('user_id', $request->user()->id)
                ->orderBy('event_date')
                ->get()
        );
    }

    /** Everything on the Calendar screen: timetabled classes, assignments due and own events. */
    public function feed(Request $request): JsonResponse
    {
        $data = $request->validate([
            'start' => ['required', 'date_format:Y-m-d'],
            'end' => ['required', 'date_format:Y-m-d', 'after_or_equal:start'],
        ]);
        $start = Carbon::parse($data['start'])->startOfDay();
        $end = Carbon::parse($data['end'])->endOfDay();
        if ($start->diffInDays($end) > 62) {
            return response()->json(['message' => 'Request at most two months at a time.'], 422);
        }

        $user = $request->user();
        $classes = match ($user->role) {
            'teacher' => $user->teachingClasses(),
            'student' => $user->enrolledClasses(),
            default => null,
        };
        $classes = $classes
            ? $classes->with('teacher:id,name')->withCount('students')->get()->where('is_archived', false)->values()
            : collect();
        $assignments = Assignment::with('schoolClass:id,name,color')->whereIn('school_class_id', $classes->pluck('id'))
            ->where('status', 'published')->whereBetween('due_at', [SchoolTime::startOf($data['start']), SchoolTime::endOf($data['end'])])->get();
        $events = CalendarEvent::where('user_id', $user->id)->whereDate('event_date', '<=', $data['end'])->get();

        $items = [];
        foreach (CarbonPeriod::create($start, $end->copy()->startOfDay()) as $day) {
            $date = $day->toDateString();
            foreach ($classes as $class) {
                $days = array_map(fn ($d) => ucfirst(strtolower(substr($d, 0, 3))), $class->repeat_days ?? []);
                if (in_array($day->format('D'), $days, true)) {
                    $items[] = [
                        'kind' => 'class', 'id' => $class->id, 'date' => $date, 'title' => $class->name,
                        'starts_at' => $class->starts_at, 'ends_at' => $class->ends_at, 'room' => $class->room,
                        'color' => $class->color, 'teacher' => $class->teacher?->name, 'students_count' => $class->students_count,
                    ];
                }
            }
            foreach ($events as $event) {
                if ($this->occursOn($event, $day)) {
                    $items[] = [
                        'kind' => 'event', 'id' => $event->id, 'date' => $date, 'title' => $event->title, 'type' => $event->type,
                        'starts_at' => $event->starts_at, 'ends_at' => $event->ends_at, 'school_class_id' => $event->school_class_id,
                    ];
                }
            }
        }
        foreach ($assignments as $assignment) {
            $due = SchoolTime::local($assignment->due_at);
            $items[] = [
                'kind' => 'assignment', 'id' => $assignment->id, 'date' => $due->toDateString(),
                'title' => $assignment->title, 'starts_at' => $due->format('h:i A'), 'ends_at' => null,
                'class' => $assignment->schoolClass->name, 'color' => $assignment->schoolClass->color,
            ];
        }

        // Times are stored as display strings ("08:30 AM"); untimed items come first.
        usort($items, fn ($a, $b) => [$a['date'], (int) strtotime($a['starts_at'] ?? '')] <=> [$b['date'], (int) strtotime($b['starts_at'] ?? '')]);

        return response()->json(['start' => $data['start'], 'end' => $data['end'], 'items' => $items]);
    }

    private function occursOn(CalendarEvent $event, CarbonInterface $day): bool
    {
        $first = $event->event_date;
        if ($day->lt($first)) {
            return false;
        }

        return match ($event->repeat_rule) {
            'daily' => true,
            'weekly' => $day->dayOfWeek === $first->dayOfWeek,
            // The 31st falls on the last day of shorter months.
            'monthly' => $day->day === min($first->day, $day->daysInMonth),
            default => $day->isSameDay($first),
        };
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'school_class_id' => ['nullable', 'integer', 'exists:school_classes,id'],
            'title' => ['required', 'string', 'max:255'],
            'type' => ['required', 'in:class,exam,meeting,reminder,other'],
            'event_date' => ['required', 'date'],
            'starts_at' => ['nullable', 'string', 'max:20'],
            'ends_at' => ['nullable', 'string', 'max:20'],
            'repeat_rule' => ['sometimes', 'in:does_not_repeat,daily,weekly,monthly'],
            'remind_minutes_before' => ['nullable', 'integer', 'between:0,43200'],
        ]);

        $event = CalendarEvent::create([...$data, 'user_id' => $request->user()->id]);

        return response()->json($event, 201);
    }

    public function destroy(Request $request, CalendarEvent $calendarEvent): JsonResponse
    {
        if ((int) $calendarEvent->user_id !== (int) $request->user()->id) {
            return response()->json(['message' => 'Forbidden for this event.'], 403);
        }

        $calendarEvent->delete();

        return response()->json(['message' => 'Event deleted.']);
    }
}
