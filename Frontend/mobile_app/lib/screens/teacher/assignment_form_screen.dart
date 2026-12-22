import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/attachment.dart';
import '../../widgets/loads.dart';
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

  bool get _isPublished => _old['status'] == 'published';

  @override
  void dispose() {
    for (final c in [_title, _instructions, _points, _doc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final old = _due ?? DateTime(now.year, now.month, now.day + 7, 23, 59);
    final day = await showDatePicker(
      context: context,
      initialDate: old.isBefore(now) ? now : old,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
      helpText: 'Due date',
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(old), helpText: 'Due time');
    if (!mounted) return;
    setState(() => _due = DateTime(day.year, day.month, day.day, time?.hour ?? old.hour, time?.minute ?? old.minute));
  }

  Future<void> _save(String status) async {
    final points = int.tryParse(_points.text);
    final doc = _doc.text.trim();
    final problem = _title.text.trim().isEmpty
        ? 'Enter a title.'
        : points == null || points < 1
            ? 'Enter how many points it is worth.'
            : doc.isNotEmpty && !isWebLink(doc)
                ? 'The link must start with https://'
                : status == 'published' && !_isPublished && (_due?.isBefore(DateTime.now()) ?? false)
                    ? 'The due date has already passed.'
                    : null;
    if (problem != null) return showMessage(context, problem);

    final body = {
      'title': _title.text.trim(),
      'instructions': _instructions.text.trim(),
      'points': points,
      'due_at': _due?.toUtc().toIso8601String(),
      'attachment_url': _file,
      'google_doc_url': doc.isEmpty ? null : doc,
      'allow_late_submissions': _allowLate,
      'notify_students': _notify,
      'status': status,
    };
    final ok = await run(
      () => widget.assignment == null
          ? Api.instance.post('/assignments', {...body, 'school_class_id': widget.schoolClass['id']})
          : Api.instance.patch('/assignments/${_old['id']}', body),
    );
    if (ok && mounted) {
      popWith(context, status == 'draft' ? 'Draft saved.' : (_isPublished ? 'Assignment updated.' : 'Assignment published.'));
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.assignment == null ? 'New Assignment' : 'Edit Assignment',
        bottom: _isPublished
            ? AppButton('Save changes', busy: busy, onPressed: () => _save('published'))
            : Row(
                children: [
                  Expanded(
                    child: AppButton('Save draft', secondary: true, onPressed: busy ? null : () => _save('draft')),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: AppButton('Publish', busy: busy, onPressed: () => _save('published'))),
                ],
              ),
        children: [
          AppField(
            controller: _title,
            label: 'Title',
            hint: 'e.g. Photosynthesis Essay',
            capitals: TextCapitalization.sentences,
          ),
          FieldLabel('Class', child: Note(textOr(widget.schoolClass['name']))),
          AppField(
            controller: _instructions,
            label: 'Instructions',
            hint: 'What should students do?',
            lines: 3,
            capitals: TextCapitalization.sentences,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 110, child: AppField(controller: _points, label: 'Points', keyboard: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(
                child: PickerField(
                  label: 'Due',
                  value: _due == null ? null : momentText(_due!),
                  hint: 'No due date',
                  onTap: _pickDue,
                  onClear: () => setState(() => _due = null),
                ),
              ),
            ],
          ),
          const SectionLabel('Attachment (optional)'),
          FileAttachment(url: _file, onChanged: (url) => setState(() => _file = url)),
          AppField(
            controller: _doc,
            label: 'Google Doc link',
            hint: 'https://docs.google.com/…',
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
