import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

/// Creates a class for a teacher. With [approval], an approved class request fills in the form.
class DirectorAddClassScreen extends StatefulWidget {
  final Map<String, dynamic>? approval;

  const DirectorAddClassScreen({super.key, this.approval});

  @override
  State<DirectorAddClassScreen> createState() => _DirectorAddClassScreenState();
}

class _DirectorAddClassScreenState extends State<DirectorAddClassScreen> with ApiScreen {
  late final _name = TextEditingController(text: widget.approval?['position_or_subject'] as String?);
  final _subject = TextEditingController();
  final _room = TextEditingController();
  TimeOfDay? _start;
  TimeOfDay? _end;
  final Set<String> _days = {};
  int? _teacherId;
  List<Map<String, dynamic>> _teachers = [];

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Future<VoidCallback> fetch() async {
    final staff = await ApiService.instance.getStaff(branchId: asInt(widget.approval?['branch_id']));
    return () => _teachers = staff.where((s) => s['role'] == 'teacher').toList();
  }

  @override
  void dispose() {
    for (final c in [_name, _subject, _room]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime({required bool start}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (start ? _start : _end) ?? _start ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null) setState(() => start ? _start = picked : _end = picked);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final subject = _subject.text.trim();
    if (name.isEmpty || subject.isEmpty || _teacherId == null) {
      showMessage(context, 'Enter a class name and a subject, and choose a teacher.');
      return;
    }
    if (_start != null && _end != null && !_end!.isAfter(_start!)) {
      showMessage(context, 'The class ends before it starts.');
      return;
    }
    Map<String, dynamic>? created;
    await submit(() async {
      created = await ApiService.instance.createClass({
        'name': name,
        'subject': subject,
        'teacher_id': _teacherId,
        if (_room.text.trim().isNotEmpty) 'room': _room.text.trim(),
        if (_start != null) 'starts_at': apiTime(_start!),
        if (_end != null) 'ends_at': apiTime(_end!),
        if (_days.isNotEmpty) 'repeat_days': [for (final d in _weekdays) if (_days.contains(d)) d],
        'approval_id': ?asInt(widget.approval?['id']),
      });
    });
    if (created == null || !mounted) return;
    showMessage(context, '$name was created. Students can join with the code ${created!['class_code']}.');
    closeForm(context, '/director/academics');
  }

  @override
  Widget build(BuildContext context) {
    final fromRequest = widget.approval != null;
    return DirectorShell(
      activeNav: fromRequest ? 'Approvals' : 'Academics',
      title: 'Create class',
      subtitle: fromRequest ? 'Approvals / ${textOr(widget.approval!['title'])}' : 'Academics / Create class',
      child: content(
        () => Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DirectorHeading('Class details'),
                  const SizedBox(height: 16),
                  DirectorCardRow(
                    children: [
                      DirectorTextField(label: 'Class name', hint: 'e.g. Grade 9 Biology', controller: _name),
                      DirectorTextField(label: 'Subject', hint: 'e.g. Biology', controller: _subject),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DirectorCardRow(
                    children: [
                      DirectorDropdown<int>(
                        label: 'Teacher',
                        value: _teacherId,
                        hint: _teachers.isEmpty ? 'Add a teacher first' : 'Choose',
                        items: [
                          for (final t in _teachers)
                            (
                              value: asInt(t['id'])!,
                              label: ApiService.instance.isDirector
                                  ? '${textOr(t['name'])} (${relationName(t['branch'], 'No branch')})'
                                  : textOr(t['name']),
                            ),
                        ],
                        onChanged: (v) => setState(() => _teacherId = v),
                      ),
                      DirectorTextField(label: 'Room', hint: 'e.g. B12', controller: _room),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Days', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final d in _weekdays)
                        DirectorChip(
                          label: d,
                          selected: _days.contains(d),
                          onTap: () => setState(() => _days.contains(d) ? _days.remove(d) : _days.add(d)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      DirectorButton.soft(
                        _start == null ? 'Start time' : 'Starts ${_start!.format(context)}',
                        onPressed: () => _pickTime(start: true),
                      ),
                      const SizedBox(width: 10),
                      DirectorButton.soft(
                        _end == null ? 'End time' : 'Ends ${_end!.format(context)}',
                        onPressed: () => _pickTime(start: false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      DirectorButton(busy ? 'Saving...' : 'Create class', onPressed: busy ? null : _save),
                      const SizedBox(width: 10),
                      DirectorButton.soft('Cancel', onPressed: () => Navigator.maybePop(context)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
