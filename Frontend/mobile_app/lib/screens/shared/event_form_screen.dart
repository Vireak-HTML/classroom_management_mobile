import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';

const eventTypes = {'class': 'Class', 'exam': 'Exam', 'meeting': 'Meeting', 'reminder': 'Reminder', 'other': 'Other'};
const _repeats = {
  'does_not_repeat': 'Does not repeat',
  'daily': 'Every day',
  'weekly': 'Every week',
  'monthly': 'Every month',
};

/// Adds an event to the person's own calendar.
class EventFormScreen extends StatefulWidget {
  const EventFormScreen({this.title = '', this.day, super.key});

  final String title;
  final DateTime? day;

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> with Busy {
  late final _title = TextEditingController(text: widget.title);
  late DateTime _day = widget.day ?? DateTime.now();
  String _type = 'reminder';
  String _repeat = 'does_not_repeat';
  String? _starts;
  String? _ends;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDay() => showDatePicker(
        context: context,
        initialDate: _day,
        firstDate: DateTime(DateTime.now().year - 1),
        lastDate: DateTime(DateTime.now().year + 3),
      );

  Future<void> _save() async {
    final ok = await send(
      () => Api.instance.post('/calendar-events', {
        'title': _title.text.trim(),
        'type': _type,
        'event_date': isoDate(_day),
        'starts_at': _starts,
        'ends_at': _ends,
        'repeat_rule': _repeat,
      }),
    );
    if (ok && mounted) popWith(context, 'Added to your calendar.');
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: 'New Event',
        action: 'Save event',
        onSubmit: _save,
        busy: busy,
        problem: problem,
        children: [
          AppField(
            controller: _title,
            label: 'Title',
            hint: 'e.g. Parent-teacher meeting',
            check: need('Enter a title.'),
            capitals: TextCapitalization.sentences,
            last: true,
          ),
          FieldLabel(
            'Type',
            child: ChoicePills(options: eventTypes, selected: {_type}, onTap: (type) => setState(() => _type = type)),
          ),
          PickerField<DateTime>(
            label: 'Date',
            text: dayText(_day),
            icon: Icons.calendar_today_outlined,
            pick: _pickDay,
            onPicked: (day) => setState(() => _day = day),
          ),
          TimeRangeFields(
            what: 'event',
            starts: _starts,
            ends: _ends,
            startHint: 'All day',
            endHint: 'Optional',
            endOptional: true,
            onChanged: (starts, ends) => setState(() {
              _starts = starts;
              _ends = ends;
            }),
          ),
          ChoiceField(
            label: 'Repeat',
            options: _repeats,
            value: _repeat,
            onChanged: (repeat) => setState(() => _repeat = repeat),
          ),
          const Note('Only you can see your events.'),
        ],
      );
}
