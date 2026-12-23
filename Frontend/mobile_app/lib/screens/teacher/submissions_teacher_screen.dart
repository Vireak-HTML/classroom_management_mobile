import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/attachment.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';

enum _Filter { all, toGrade, graded, missing }

class SubmissionsTeacherScreen extends StatefulWidget {
  const SubmissionsTeacherScreen({required this.id, required this.schoolClass, super.key});

  /// The assignment.
  final int id;
  final Json schoolClass;

  @override
  State<SubmissionsTeacherScreen> createState() => _SubmissionsTeacherScreenState();
}

class _SubmissionsTeacherScreenState extends State<SubmissionsTeacherScreen> with Loads, Busy {
  Json _assignment = {};
  List<Json> _work = [];
  _Filter _filter = _Filter.all;

  @override
  Future<VoidCallback> fetch() async {
    final [assignment, work] = await Future.wait([
      Api.instance.get('/assignments/${widget.id}'),
      Api.instance.get('/assignments/${widget.id}/submissions'),
    ]);
    return () {
      _assignment = asMap(assignment);
      _work = asMaps(work);
    };
  }

  static _Filter _group(Json w) => switch (w['status']) {
        'missing' => _Filter.missing,
        'graded' => _Filter.graded,
        _ => _Filter.toGrade,
      };

  int _count(_Filter f) => _work.where((w) => _group(w) == f).length;

  Future<void> _remind() => run(() async {
        final result = asMap(await Api.instance.post('/assignments/${widget.id}/remind-missing'));
        if (mounted) showMessage(context, '${plural(asInt(result['reminded_count']) ?? 0, 'student')} reminded.');
      });

  Future<void> _grade(Json work) async {
    final saved = await showSheet<bool>(
      context,
      title: textOr(asMap(work['student'])['name'], 'Student'),
      builder: (_) => _GradeForm(work: work, points: asNum(_assignment['points']) ?? 100),
    );
    if ((saved ?? false) && mounted) {
      showMessage(context, 'Grade saved.');
      await reload(quiet: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final missing = _count(_Filter.missing);
    final shown = _work.where((w) => _filter == _Filter.all || _group(w) == _filter).toList();
    return AppPage(
      title: 'Submissions',
      onRefresh: reload,
      bottom: loaded && missing > 0
          ? AppButton('Remind missing students ($missing)', secondary: true, busy: busy, onPressed: _remind)
          : null,
      children: content(() => [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  textOr(_assignment['title']),
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w500, color: context.colors.onSurface),
                ),
                const SizedBox(height: 4),
                Note('${widget.schoolClass['name']} · ${dueText(_assignment['due_at']).replaceFirst('Due', 'due')}'),
              ],
            ),
            EvenRow(
              children: [
                StatTile(value: '${_work.length - missing}', label: 'Turned in'),
                StatTile(value: '$missing', label: 'Not turned in', valueColor: context.colors.danger),
                StatTile(value: '${_count(_Filter.graded)}', label: 'Graded', valueColor: context.colors.success),
              ],
            ),
            FilterPills(
              options: {
                _Filter.all: 'All ${_work.length}',
                _Filter.toGrade: 'To grade ${_count(_Filter.toGrade)}',
                _Filter.graded: 'Graded ${_count(_Filter.graded)}',
                _Filter.missing: 'Not turned in $missing',
              },
              value: _filter,
              onChanged: (f) => setState(() => _filter = f),
            ),
            if (shown.isEmpty)
              Note(_work.isEmpty ? 'This class has no students yet.' : 'Nobody here.', center: true)
            else
              ListCard(children: [for (final w in shown) _row(w)]),
          ]),
    );
  }

  Widget _row(Json w) {
    final student = asMap(w['student']);
    final group = _group(w);
    final submitted = parseTime(w['submitted_at']);
    return RowTile(
      leading: Avatar(name: student['name'], url: student['avatar_url'], size: 38),
      title: textOr(student['name'], 'Student'),
      subtitle: group == _Filter.missing
          ? 'Not turned in'
          : '${w['status'] == 'late' ? 'Late · ' : ''}${submitted == null ? 'Turned in' : momentText(submitted)}',
      trailing: switch (group) {
        _Filter.missing => const Pill('Missing', tone: Tone.danger),
        _Filter.graded => Pill('${numberText(w['score'])}/${numberText(_assignment['points'])}', tone: Tone.success),
        _ => const Pill('Needs grading'),
      },
      onTap: group == _Filter.missing ? null : () => _grade(w),
    );
  }
}

class _GradeForm extends StatefulWidget {
  const _GradeForm({required this.work, required this.points});

  final Json work;
  final num points;

  @override
  State<_GradeForm> createState() => _GradeFormState();
}

class _GradeFormState extends State<_GradeForm> with Busy {
  late final _score = TextEditingController(text: widget.work['score'] == null ? '' : numberText(widget.work['score']));
  late final _feedback = TextEditingController(text: textOr(widget.work['feedback']));
  String? _problem;

  @override
  void dispose() {
    _score.dispose();
    _feedback.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final score = num.tryParse(_score.text.trim().replaceAll(',', '.'));
    if (score == null || score < 0 || score > widget.points) {
      return setState(() => _problem = 'Enter a score from 0 to ${numberText(widget.points)}.');
    }
    setState(() => _problem = null);
    try {
      setState(() => busy = true);
      await Api.instance.post('/submissions/${widget.work['id']}/grade', {'score': score, 'feedback': _feedback.text.trim()});
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (e) {
      // A message at the bottom of the page would be hidden behind this panel.
      if (mounted) setState(() => _problem = describeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final note = textOr(widget.work['note_to_teacher']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttachedLinks(fileUrl: widget.work['file_url'], linkUrl: widget.work['google_doc_url']),
        if (note.isNotEmpty) ...[const SizedBox(height: 14), Note('Note from the student: $note')],
        const SizedBox(height: 18),
        AppField(
          controller: _score,
          label: 'Score out of ${numberText(widget.points)}',
          hint: '0–${numberText(widget.points)}',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: 14),
        AppField(
          controller: _feedback,
          label: 'Feedback (optional)',
          hint: 'What went well, and what is next?',
          lines: 3,
          capitals: TextCapitalization.sentences,
        ),
        if (_problem != null) ...[
          const SizedBox(height: 12),
          Text(_problem!, style: TextStyle(fontSize: 13, color: context.colors.danger)),
        ],
        const SizedBox(height: 18),
        AppButton('Save grade', busy: busy, onPressed: _save),
      ],
    );
  }
}
