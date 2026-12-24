import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/chips.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../approvals/approvals_api.dart';
import '../staff/staff_api.dart';
import 'academics_api.dart';

/// Creates a class for a teacher. With an [approvalId], an approved class request fills in the form.
class ClassFormScreen extends StatefulWidget {
  final int? approvalId;

  const ClassFormScreen({super.key, this.approvalId});

  @override
  State<ClassFormScreen> createState() => _ClassFormScreenState();
}

class _ClassFormScreenState extends State<ClassFormScreen> with ApiScreen {
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  final _name = TextEditingController();
  final _subject = TextEditingController();
  final _room = TextEditingController();
  final _start = TextEditingController();
  final _end = TextEditingController();
  Set<String> _days = {};
  int? _teacherId;
  List<Map<String, dynamic>> _teachers = [];

  ({String label, String path}) get _parent => widget.approvalId == null
      ? (label: 'Academics', path: '/director/academics')
      : (label: 'Approvals', path: '/director/approvals');

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final id = widget.approvalId;
    final approval = id == null ? null : await api.getApproval(id);
    final staff = await api.getStaff(branchId: asInt(approval?['branch_id']));
    return () {
      _teachers = [for (final s in staff) if (s['role'] == 'teacher') s];
      if (approval != null) _name.text = textOr(approval['position_or_subject'], '');
    };
  }

  @override
  void dispose() {
    for (final c in [_name, _subject, _room, _start, _end]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _classTime(TextEditingController field) {
    final time = AppTimeField.timeOf(field.text);
    return time == null ? null : apiTime(time);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    Map<String, dynamic> created = {};
    final saved = await submit(() async {
      created = await ApiService.instance.createClass({
        'name': name,
        'subject': _subject.text.trim(),
        'teacher_id': _teacherId,
        'room': ?optionalText(_room.text),
        'starts_at': ?_classTime(_start),
        'ends_at': ?_classTime(_end),
        if (_days.isNotEmpty) 'repeat_days': _weekdays.where(_days.contains).toList(),
        'approval_id': ?widget.approvalId,
      });
    });
    if (!saved || !mounted) return;
    showMessage(context, '$name was created. Students can join with the code ${created['class_code']}.');
    context.leaveForm(_parent.path);
  }

  String _teacherLabel(Map<String, dynamic> t) => ApiService.instance.isDirector
      ? '${textOr(t['name'])} (${relationName(t['branch'], 'No branch')})'
      : textOr(t['name']);

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Create class',
        parents: [_parent],
        maxWidth: AppLayout.form,
        child: content(
          () => AppCard(
            child: AppForm(
              action: 'Create class',
              busy: busy,
              onSubmit: _save,
              onCancel: () => context.leaveForm(_parent.path),
              children: [
                AppSplit.fields(
                  children: [
                    AppTextField(label: 'Class name', hint: 'e.g. Grade 9 Biology', controller: _name, required: true),
                    AppTextField(label: 'Subject', hint: 'e.g. Biology', controller: _subject, required: true),
                  ],
                ),
                AppSplit.fields(
                  children: [
                    AppDropdown<int>(
                      label: 'Teacher',
                      value: _teacherId,
                      required: true,
                      hint: _teachers.isEmpty ? 'Add a teacher first' : 'Choose',
                      items: [for (final t in _teachers) (value: asInt(t['id'])!, label: _teacherLabel(t))],
                      onChanged: (v) => setState(() => _teacherId = v),
                    ),
                    AppTextField(label: 'Room', hint: 'e.g. B12', controller: _room),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Days'),
                    AppChips.many(
                      options: [for (final d in _weekdays) (value: d, label: d)],
                      selected: _days,
                      onChanged: (days) => setState(() => _days = days),
                    ),
                  ],
                ),
                AppSplit.fields(
                  children: [
                    AppTimeField(label: 'Starts at', controller: _start),
                    AppTimeField(
                      label: 'Ends at',
                      controller: _end,
                      check: (end) => end.isNotEmpty && _start.text.isNotEmpty && end.compareTo(_start.text) <= 0
                          ? 'The class ends before it starts.'
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
