import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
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
  late String _color = textOr(_old['color'], classColors.keys.first).toUpperCase();
  late final _days = {
    // Any week has every day once.
    for (var i = 1; i <= 7; i++)
      if (meetsOn(_old, DateTime(2024, 1, i))) weekdays[i - 1],
  };

  bool get _isNew => widget.schoolClass == null;

  @override
  void dispose() {
    for (final c in [_name, _subject, _room]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final body = {
      'name': _name.text.trim(),
      'subject': _subject.text.trim(),
      'room': _room.text.trim(),
      'starts_at': _starts,
      'ends_at': _ends,
      'repeat_days': [for (final day in weekdays) if (_days.contains(day)) day],
      'color': _color,
    };
    Json saved = {};
    final ok = await send(() async {
      saved = asMap(
        _isNew ? await Api.instance.post('/classes', body) : await Api.instance.patch('/classes/${_old['id']}', body),
      );
    });
    if (!ok || !mounted) return;
    if (!_isNew) return popWith(context, 'Class updated.');
    // The next thing a new class needs is students.
    showMessage(context, '${saved['name']} is ready. Add your students.');
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (_) => AddStudentsTeacherScreen(schoolClass: saved)),
    );
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: _isNew ? 'New Class' : 'Edit Class',
        action: _isNew ? 'Create class' : 'Save changes',
        onSubmit: _save,
        busy: busy,
        problem: problem,
        children: [
          AppField(
            controller: _name,
            label: 'Class name',
            hint: 'e.g. AP Biology',
            check: need('Enter a class name.'),
            capitals: TextCapitalization.words,
          ),
          AppField(
            controller: _subject,
            label: 'Subject',
            hint: 'e.g. Science',
            check: need('Enter a subject.'),
            capitals: TextCapitalization.words,
          ),
          AppField(
            controller: _room,
            label: 'Room (optional)',
            hint: 'e.g. Lab 402',
            capitals: TextCapitalization.words,
            action: TextInputAction.done,
          ),
          TimeRangeFields(
            what: 'class',
            starts: _starts,
            ends: _ends,
            onChanged: (starts, ends) => setState(() {
              _starts = starts;
              _ends = ends;
            }),
          ),
          FieldLabel(
            'Repeats on',
            child: ChoicePills(
              options: {for (final day in weekdays) day: day},
              selected: _days,
              onTap: (day) => setState(() => _days.contains(day) ? _days.remove(day) : _days.add(day)),
            ),
          ),
          FieldLabel(
            'Color',
            child: ColorChoice(value: _color, onChanged: (color) => setState(() => _color = color)),
          ),
        ],
      );
}
