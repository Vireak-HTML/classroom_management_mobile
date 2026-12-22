import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import 'assignment_form_screen.dart';
import 'submissions_teacher_screen.dart';

enum _Group { active, drafts, past }

class AssignmentsTeacherScreen extends StatefulWidget {
  const AssignmentsTeacherScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<AssignmentsTeacherScreen> createState() => _AssignmentsTeacherScreenState();
}

class _AssignmentsTeacherScreenState extends State<AssignmentsTeacherScreen> with Loads, Busy {
  List<Json> _assignments = [];
  _Group _group = _Group.active;

  @override
  Future<VoidCallback> fetch() async {
    final assignments = asMaps(await Api.instance.get('/assignments', {'school_class_id': widget.schoolClass['id']}));
    return () => _assignments = assignments;
  }

  static int _toGrade(Json a) => asInt(a['to_grade_count']) ?? 0;

  static int _turnedIn(Json a) => asInt(a['turned_in_count']) ?? 0;

  /// Work stays active until it is past due and nothing waits for a grade.
  static _Group _groupOf(Json a) {
    if (a['status'] == 'draft') return _Group.drafts;
    final due = parseTime(a['due_at']);
    return due != null && due.isBefore(DateTime.now()) && _toGrade(a) == 0 ? _Group.past : _Group.active;
  }

  int _sum(int Function(Json) count) => _assignments.fold(0, (sum, a) => sum + count(a));

  Future<void> _menu(Json a) async {
    final action = await choose(
      context,
      title: textOr(a['title']),
      options: {
        'edit': 'Edit',
        if (a['status'] == 'published' && _turnedIn(a) < (asInt(asMap(a['school_class'])['students_count']) ?? 0))
          'remind': 'Remind students who have not turned it in',
        if (a['status'] == 'published' && _turnedIn(a) == 0) 'draft': 'Move back to drafts',
        if (a['status'] == 'draft') 'publish': 'Publish now',
      },
    );
    if (action == null || !mounted) return;
    if (action == 'edit') return open<void>(AssignmentFormScreen(schoolClass: widget.schoolClass, assignment: a));
    await run(() async {
      final String message;
      if (action == 'remind') {
        final result = asMap(await Api.instance.post('/assignments/${a['id']}/remind-missing'));
        message = '${plural(asInt(result['reminded_count']) ?? 0, 'student')} reminded.';
      } else {
        await Api.instance.patch('/assignments/${a['id']}', {'status': action == 'draft' ? 'draft' : 'published'});
        message = action == 'draft' ? 'Moved to drafts.' : 'Assignment published.';
      }
      if (mounted) showMessage(context, message);
      await reload(quiet: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _assignments.where((a) => _groupOf(a) == _group).toList();
    int count(_Group g) => _assignments.where((a) => _groupOf(a) == g).length;
    return AppPage(
      title: 'Assignments',
      onRefresh: reload,
      fab: AppFab(
        tooltip: 'New assignment',
        onPressed: () => open<void>(AssignmentFormScreen(schoolClass: widget.schoolClass)),
      ),
      children: content(() => [
            EvenRow(
              children: [
                StatTile(value: '${_sum(_toGrade)}', label: 'To grade', tone: Tone.info),
                StatTile(value: '${_sum((a) => _turnedIn(a) - _toGrade(a))}', label: 'Graded', tone: Tone.success),
              ],
            ),
            FilterPills(
              options: {
                _Group.active: 'Active ${count(_Group.active)}',
                _Group.drafts: 'Drafts ${count(_Group.drafts)}',
                _Group.past: 'Past ${count(_Group.past)}',
              },
              value: _group,
              onChanged: (g) => setState(() => _group = g),
            ),
            if (shown.isEmpty)
              EmptyNote(
                switch (_group) {
                  _Group.active => 'Tap + to give your class something to work on.',
                  _Group.drafts => 'Assignments you save as a draft appear here.',
                  _Group.past => 'Assignments that are past due and fully graded appear here.',
                },
                title: _assignments.isEmpty ? 'No assignments yet' : 'Nothing here',
                icon: Icons.assignment_outlined,
              ),
            for (final a in shown) _card(a),
          ]),
    );
  }

  Widget _card(Json a) {
    final c = context.colors;
    final due = parseTime(a['due_at']);
    final urgent = _group == _Group.active && due != null && due.isBefore(DateTime.now().add(const Duration(days: 1)));
    final students = asInt(asMap(a['school_class'])['students_count']) ?? 0;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 16),
      accent: _group == _Group.active ? (urgent ? c.danger : c.primary) : null,
      onTap: () => open<void>(
        _group == _Group.drafts
            ? AssignmentFormScreen(schoolClass: widget.schoolClass, assignment: a)
            : SubmissionsTeacherScreen(id: asInt(a['id'])!, schoolClass: widget.schoolClass),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Pill(dueText(a['due_at']), tone: urgent ? Tone.danger : Tone.info),
                ),
              ),
              IconButton(
                tooltip: 'More for ${a['title']}',
                onPressed: busy ? null : () => _menu(a),
                icon: Icon(Icons.more_vert, size: 20, color: c.onSurfaceVariant),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  textOr(a['title']),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: c.onSurface),
                ),
                const SizedBox(height: 4),
                Note('${numberText(a['points'])} points'),
                if (_group != _Group.drafts) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: students == 0 ? 0 : (_turnedIn(a) / students).clamp(0, 1),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    backgroundColor: c.track,
                    color: urgent ? c.danger : c.primary,
                  ),
                  const SizedBox(height: 8),
                  Note('${_turnedIn(a)}/$students turned in${_toGrade(a) > 0 ? ' · ${_toGrade(a)} to grade' : ''}'),
                ] else ...[
                  const SizedBox(height: 6),
                  Note('Last edited ${midSentence(agoText(a['updated_at']))}'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
