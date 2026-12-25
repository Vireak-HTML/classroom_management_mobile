import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import 'submit_work_screen.dart';

class AssignmentsStudentScreen extends StatefulWidget {
  const AssignmentsStudentScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<AssignmentsStudentScreen> createState() => _AssignmentsStudentScreenState();
}

class _AssignmentsStudentScreenState extends State<AssignmentsStudentScreen> with Loads {
  List<Json> _assignments = [];

  @override
  Future<VoidCallback> fetch() async {
    final far = DateTime(9999);
    final assignments = asMaps(await Api.instance.get('/assignments', {'school_class_id': widget.schoolClass['id']}))
      ..sort((a, b) => (parseTime(a['due_at']) ?? far).compareTo(parseTime(b['due_at']) ?? far));
    return () => _assignments = assignments;
  }

  List<Json> _withStatus(Set<String> statuses) => _assignments.where((a) => statuses.contains(workStatus(a))).toList();

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Assignments',
        subtitle: textOr(widget.schoolClass['name']),
        onRefresh: reload,
        children: content(() {
          if (_assignments.isEmpty) {
            return const [
              EmptyNote(
                'Work your teacher gives this class appears here.',
                title: 'No assignments yet',
                icon: Icons.assignment_outlined,
              ),
            ];
          }
          // Overdue work is listed first because it was due first.
          final toDo = _withStatus({'to_do', 'missing'});
          final submitted = _withStatus({'turned_in', 'late'});
          final graded = _withStatus({'graded'}).reversed.toList();
          final overdue = _withStatus({'missing'}).length;
          return [
            SectionTitle('To do', action: overdue > 0 ? Pill('$overdue overdue', tone: Tone.danger) : null),
            if (toDo.isEmpty) const Note('You are all caught up.') else _list(toDo),
            if (submitted.isNotEmpty) ...[
              const SectionTitle('Submitted', subtitle: 'Waiting for a grade'),
              _list(submitted),
            ],
            if (graded.isNotEmpty) ...[const SectionTitle('Graded'), _list(graded)],
          ];
        }),
      );

  Widget _list(List<Json> assignments) => ListCard(children: [for (final a in assignments) _row(a)]);

  Widget _row(Json a) {
    final submission = ownSubmission(a);
    final status = workStatus(a);
    final submitted = parseTime(submission?['submitted_at']);
    return RowTile(
      title: textOr(a['title']),
      subtitle: switch (status) {
        'missing' when !asBool(a['allow_late_submissions']) => 'Closed. Your teacher does not accept late work.',
        'missing' || 'to_do' => workDueText(a),
        'graded' => textOr(submission?['feedback'], 'Graded'),
        _ => submitted == null ? 'Submitted' : 'Submitted ${midSentence(momentText(submitted))}',
      },
      subtitleColor: status == 'missing' ? context.colors.danger : null,
      value: submission == null ? '${numberText(a['points'])} pts' : null,
      end: submission == null ? null : WorkPill(status, score: submission['score'], points: a['points']),
      onTap: () => open<void>(SubmitWorkScreen(id: asInt(a['id'])!, className: textOr(widget.schoolClass['name']))),
    );
  }
}
