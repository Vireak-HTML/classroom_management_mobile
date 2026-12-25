import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/attachment.dart';
import '../../widgets/ui.dart';

/// Creates an assignment, or changes [assignment].
class AssignmentFormScreen extends StatefulWidget {
  const AssignmentFormScreen({required this.schoolClass, this.assignment, super.key});

  final Json schoolClass;
  final Json? assignment;

  @override
  State<AssignmentFormScreen> createState() => _AssignmentFormScreenState();
}

class _AssignmentFormScreenState extends State<AssignmentFormScreen> with Busy {
  late final _old = widget.assignment ?? const <String, dynamic>{};
  late final _title = TextEditingController(text: textOr(_old['title']));
  late final _instructions = TextEditingController(text: textOr(_old['instructions']));
  late final _points = TextEditingController(text: textOr(_old['points'], '100'));
  late final _doc = TextEditingController(text: textOr(_old['google_doc_url']));
  late DateTime? _due = parseTime(_old['due_at']);
  late String? _file = _old['attachment_url'] as String?;
  late bool _allowLate = asBool(_old['allow_late_submissions'] ?? widget.schoolClass['allow_late_submissions'] ?? true);
  late bool _notify = asBool(_old['notify_students'] ?? widget.schoolClass['notify_on_assignments'] ?? true);

  bool get _isNew => widget.assignment == null;

  bool get _isPublished => _old['status'] == 'published';

  @override
  void dispose() {
    for (final c in [_title, _instructions, _points, _doc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<DateTime?> _pickDue() async {
    final now = DateTime.now();
    final old = _due ?? DateTime(now.year, now.month, now.day + 7, 23, 59);
    final day = await showDatePicker(
      context: context,
      initialDate: old.isBefore(now) ? now : old,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
      helpText: 'Due date',
    );
    if (day == null || !mounted) return null;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(old), helpText: 'Due time');
    return DateTime(day.year, day.month, day.day, time?.hour ?? old.hour, time?.minute ?? old.minute);
  }

  /// A draft may keep a date that has passed, but students can't get work that is already due.
  void _setDue(DateTime? due) => setState(() {
        _due = due;
        problem = null;
      });

  Future<void> _publish() async {
    if (!_isPublished && (_due?.isBefore(DateTime.now()) ?? false)) {
      return setState(() => problem = 'The due date has already passed. Choose a later one.');
    }
    await _save('published');
  }

  Future<void> _save(String status) async {
    final doc = _doc.text.trim();
    final body = {
      'title': _title.text.trim(),
      'instructions': _instructions.text.trim(),
      'points': int.parse(_points.text.trim()),
      'due_at': _due?.toUtc().toIso8601String(),
      'attachment_url': _file,
      'google_doc_url': doc.isEmpty ? null : doc,
      'allow_late_submissions': _allowLate,
      'notify_students': _notify,
      'status': status,
    };
    final ok = await send(
      () => _isNew
          ? Api.instance.post('/assignments', {...body, 'school_class_id': widget.schoolClass['id']})
          : Api.instance.patch('/assignments/${_old['id']}', body),
    );
    if (ok && mounted) {
      popWith(context, status == 'draft' ? 'Draft saved.' : (_isPublished ? 'Assignment updated.' : 'Assignment published.'));
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: _isNew ? 'New Assignment' : 'Edit Assignment',
        subtitle: textOr(widget.schoolClass['name']),
        action: _isPublished ? 'Save changes' : 'Publish',
        onSubmit: _publish,
        other: _isPublished ? null : (label: 'Save draft', onSubmit: () => _save('draft')),
        busy: busy,
        problem: problem,
        children: [
          AppField(
            controller: _title,
            label: 'Title',
            hint: 'e.g. Photosynthesis Essay',
            check: need('Enter a title.'),
            capitals: TextCapitalization.sentences,
          ),
          AppField(
            controller: _instructions,
            label: 'Instructions (optional)',
            hint: 'What should students do?',
            lines: 3,
            capitals: TextCapitalization.sentences,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.m,
            children: [
              Expanded(
                flex: 2,
                child: AppField(
                  controller: _points,
                  label: 'Points',
                  check: (text) => (int.tryParse(text) ?? 0) < 1 ? 'Enter 1 or more.' : null,
                  keyboard: TextInputType.number,
                ),
              ),
              Expanded(
                flex: 5,
                child: PickerField<DateTime>(
                  label: 'Due',
                  text: _due == null ? null : momentText(_due!),
                  hint: 'No due date',
                  icon: Icons.calendar_today_outlined,
                  pick: _pickDue,
                  onPicked: _setDue,
                  onClear: () => _setDue(null),
                ),
              ),
            ],
          ),
          const SectionTitle('Attachment (optional)'),
          FileAttachment(url: _file, onChanged: (url) => setState(() => _file = url)),
          AppField(
            controller: _doc,
            label: 'Google Doc link',
            hint: 'https://docs.google.com/…',
            check: checkLink,
            keyboard: TextInputType.url,
            action: TextInputAction.done,
          ),
          ListCard(
            children: [
              SwitchRow(
                title: 'Allow late submissions',
                value: _allowLate,
                onChanged: (v) => setState(() => _allowLate = v),
              ),
              if (!_isPublished)
                SwitchRow(
                  title: 'Notify students when published',
                  value: _notify,
                  onChanged: (v) => setState(() => _notify = v),
                ),
            ],
          ),
        ],
      );
}
