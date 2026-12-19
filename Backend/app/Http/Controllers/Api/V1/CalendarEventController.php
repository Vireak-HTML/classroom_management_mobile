<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\CalendarEvent;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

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

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'school_class_id' => ['nullable', 'exists:school_classes,id'],
            'title' => ['required', 'string', 'max:255'],
            'type' => ['required', 'in:class,exam,meeting,reminder,other'],
            'event_date' => ['required', 'date'],
            'starts_at' => ['nullable', 'string', 'max:20'],
            'ends_at' => ['nullable', 'string', 'max:20'],
            'repeat_rule' => ['nullable', 'string', 'max:50'],
            'remind_minutes_before' => ['nullable', 'integer', 'min:0'],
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
