import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import 'add_students_teacher_screen.dart';

/// Creates a class, or changes [schoolClass].
class ClassFormScreen extends StatefulWidget {
  const ClassFormScreen({this.schoolClass, super.key});

  final Json? schoolClass;

  @override
  State<ClassFormScreen> createState() => _ClassFormScreenState();
}

class _ClassFormScreenState extends State<ClassFormScreen> with Busy {
  late final _old = widget.schoolClass ?? const <String, dynamic>{};
  late final _name = TextEditingController(text: textOr(_old['name']));
  late final _subject = TextEditingController(text: textOr(_old['subject'], textOr(Api.instance.user?['subject'])));
  late final _room = TextEditingController(text: textOr(_old['room']));
  late String? _starts = _old['starts_at'] as String?;
  late String? _ends = _old['ends_at'] as String?;
  late String _color = textOr(_old['color'], classColors.first).toUpperCase();
  late final _days = {
    for (final day in weekdays)
      if (_old['repeat_days'] is List && (_old['repeat_days'] as List).any((d) => '$d'.toLowerCase().startsWith(day.toLowerCase())))
        day,
  };

  @override
  void dispose() {
    _name.dispose();
    _subject.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<String?> _pickTime(String? current) async {
    final minutes = clockMinutes(current) ?? 8 * 60;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60));
    return time == null ? current : clockText(time.hour, time.minute);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _subject.text.trim().isEmpty) {
      return showMessage(context, 'Enter a class name and a subject.');
    }
    final starts = clockMinutes(_starts);
    final ends = clockMinutes(_ends);
    if ((starts == null) != (ends == null)) {
      return showMessage(context, starts == null ? 'Choose when the class starts.' : 'Choose when the class ends.');
    }
    if (starts != null && ends != null && ends <= starts) {
      return showMessage(context, 'The class must end after it starts.');
    }
    final body = {
      'name': _name.text.trim(),
      'subject': _subject.text.trim(),
      'room': _room.text.trim(),
      'starts_at': _starts,
      'ends_at': _ends,
      'repeat_days': [for (final day in weekdays) if (_days.contains(day)) day],
      'color': _color,
    };
    Json? saved;
    final ok = await run(() async {
      saved = asMap(
        widget.schoolClass == null
            ? await Api.instance.post('/classes', body)
            : await Api.instance.patch('/classes/${_old['id']}', body),
      );
    });
    if (!ok || !mounted) return;
    if (widget.schoolClass != null) return popWith(context, 'Class updated.');
    // The next thing a new class needs is students.
    showMessage(context, '${saved!['name']} is ready. Add your students.');
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (_) => AddStudentsTeacherScreen(schoolClass: saved!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.schoolClass == null;
    return AppPage(
      title: isNew ? 'New Class' : 'Edit Class',
      bottom: AppButton(isNew ? 'Create class' : 'Save changes', busy: busy, onPressed: _save),
      children: [
        AppField(controller: _name, label: 'Class name', hint: 'e.g. AP Biology', capitals: TextCapitalization.words),
        AppField(controller: _subject, label: 'Subject', hint: 'e.g. Science', capitals: TextCapitalization.words),
        AppField(controller: _room, label: 'Room', hint: 'e.g. Lab 402', capitals: TextCapitalization.words),
        Row(
          children: [
            Expanded(
              child: PickerField(
                label: 'Starts',
                value: _starts,
                hint: 'Choose',
                onTap: () async {
                  final time = await _pickTime(_starts);
                  if (mounted) setState(() => _starts = time);
                },
                onClear: () => setState(() => _starts = _ends = null),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PickerField(
                label: 'Ends',
                value: _ends,
                hint: 'Choose',
                onTap: () async {
                  final time = await _pickTime(_ends ?? _starts);
                  if (mounted) setState(() => _ends = time);
                },
              ),
            ),
          ],
        ),
        const SectionLabel('Repeats on'),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final day in weekdays)
              _RoundChoice(
                label: day,
                selected: _days.contains(day),
                color: context.colors.primary,
                onTap: () => setState(() => _days.contains(day) ? _days.remove(day) : _days.add(day)),
                child: Text(
                  day.substring(0, 1),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _days.contains(day) ? Colors.white : context.colors.onSurface,
                  ),
                ),
              ),
          ],
        ),
        const SectionLabel('Color'),
        Row(
          children: [
            for (final (i, color) in classColors.indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              _RoundChoice(
                label: 'Color ${i + 1}',
                selected: true,
                color: classColor(color),
                onTap: () => setState(() => _color = color),
                child: _color == color ? const Icon(Icons.check, size: 20, color: Colors.white) : const SizedBox(),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _RoundChoice extends StatelessWidget {
  const _RoundChoice({required this.label, required this.selected, required this.color, required this.onTap, required this.child});

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: selected ? color : context.colors.card,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: SizedBox.square(dimension: 42, child: Center(child: child))),
        ),
      );
}
