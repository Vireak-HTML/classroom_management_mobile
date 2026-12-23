import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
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

  Future<void> _pickDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 3),
    );
    if (day != null && mounted) setState(() => _day = day);
  }

  Future<void> _pickTime({required bool start}) async {
    final minutes = clockMinutes(start ? _starts : _ends ?? _starts) ?? 9 * 60;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60));
    if (time == null || !mounted) return;
    setState(() => start ? _starts = clockText(time.hour, time.minute) : _ends = clockText(time.hour, time.minute));
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return showMessage(context, 'Enter a title.');
    final starts = clockMinutes(_starts);
    final ends = clockMinutes(_ends);
    if (ends != null && (starts == null || ends <= starts)) {
      return showMessage(context, 'The event must end after it starts.');
    }
    final ok = await run(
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
  Widget build(BuildContext context) => AppPage(
        title: 'New Event',
        bottom: AppButton('Save event', busy: busy, onPressed: _save),
        children: [
          AppField(
            controller: _title,
            label: 'Title',
            hint: 'e.g. Parent-teacher meeting',
            capitals: TextCapitalization.sentences,
            action: TextInputAction.done,
          ),
          FieldLabel(
            'Type',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in eventTypes.entries)
                  ChoicePill(type.value, selected: _type == type.key, onTap: () => setState(() => _type = type.key)),
              ],
            ),
          ),
          PickerField(label: 'Date', value: dayText(_day), onTap: _pickDay),
          Row(
            children: [
              Expanded(
                child: PickerField(
                  label: 'Starts',
                  value: _starts,
                  hint: 'All day',
                  onTap: () => _pickTime(start: true),
                  onClear: () => setState(() => _starts = _ends = null),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PickerField(
                  label: 'Ends',
                  value: _ends,
                  hint: 'Optional',
                  onTap: _starts == null ? null : () => _pickTime(start: false),
                  onClear: () => setState(() => _ends = null),
                ),
              ),
            ],
          ),
          PickerField(
            label: 'Repeat',
            value: _repeats[_repeat],
            onTap: () async {
              final repeat = await choose(context, title: 'Repeat', options: _repeats, selected: _repeat);
              if (repeat != null && mounted) setState(() => _repeat = repeat);
            },
          ),
          const Note('Only you can see your events.'),
        ],
      );
}
