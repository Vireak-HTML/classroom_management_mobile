import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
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
        onRefresh: reload,
        children: content(() {
          // Overdue work is listed first because it was due first.
          final toDo = _withStatus({'to_do', 'missing'});
          final submitted = _withStatus({'turned_in', 'late'});
          final graded = _withStatus({'graded'}).reversed.toList();
          final overdue = _withStatus({'missing'}).length;
          return [
            SectionLabel(textOr(widget.schoolClass['name'])),
            if (_assignments.isEmpty)
              const EmptyNote(
                'Work your teacher gives this class appears here.',
                title: 'No assignments yet',
                icon: Icons.assignment_outlined,
              )
            else ...[
              SectionTitle('To do', action: overdue > 0 ? Pill('$overdue overdue', tone: Tone.danger) : null),
              if (toDo.isEmpty) const Note('You are all caught up.'),
              for (final a in toDo) _card(a),
              if (submitted.isNotEmpty) ...[
                const SectionTitle('Submitted', action: Note('Waiting for a grade')),
                for (final a in submitted) _card(a),
              ],
              if (graded.isNotEmpty) ...[
                const SectionTitle('Graded'),
                for (final a in graded) _card(a),
              ],
            ],
          ];
        }),
      );

  Widget _card(Json a) {
    final c = context.colors;
    final submission = ownSubmission(a);
    final status = workStatus(a);
    final submitted = parseTime(submission?['submitted_at']);
    final closed = status == 'missing' && !asBool(a['allow_late_submissions']);
    void openWork() => open<void>(SubmitWorkScreen(id: asInt(a['id'])!, className: textOr(widget.schoolClass['name'])));
    return AppCard(
      onTap: openWork,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  textOr(a['title']),
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.onSurface),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                submission?['score'] != null
                    ? '${numberText(submission!['score'])}/${numberText(a['points'])}'
                    : '${numberText(a['points'])} pts',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            switch (status) {
              'missing' => 'Overdue · was ${dueText(a['due_at']).replaceFirst('Due', 'due')}',
              'to_do' => dueText(a['due_at']),
              'graded' => textOr(submission?['feedback'], 'Graded'),
              _ => '${status == 'late' ? 'Submitted late' : 'Submitted'}${submitted == null ? '' : ' ${midSentence(momentText(submitted))}'}',
            },
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: switch (status) {
                'missing' => c.danger,
                'turned_in' || 'late' => c.success,
                _ => c.onSurfaceVariant,
              },
            ),
          ),
          if (status == 'missing' || status == 'to_do') ...[
            const SizedBox(height: 14),
            if (closed)
              const Note('Closed. Your teacher does not accept late work for this one.')
            else
              AppButton('Submit work', compact: true, secondary: status == 'to_do', onPressed: openWork),
          ],
        ],
      ),
    );
  }
}
