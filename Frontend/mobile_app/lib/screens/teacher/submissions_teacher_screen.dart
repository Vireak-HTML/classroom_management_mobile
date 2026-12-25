import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/attachment.dart';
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
      isForm: true,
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
      subtitle: textOr(widget.schoolClass['name']),
      onRefresh: reload,
      bottom: loaded && missing > 0
          ? AppButton('Remind missing students ($missing)', secondary: true, busy: busy, onPressed: _remind)
          : null,
      children: content(() => [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(textOr(_assignment['title']), style: context.text.titleLarge),
                Note(dueText(_assignment['due_at'])),
              ],
            ),
            EvenRow(
              children: [
                StatTile(value: '${_work.length - missing}', label: 'Turned in'),
                StatTile(value: '$missing', label: 'Not turned in', tone: Tone.danger),
                StatTile(value: '${_count(_Filter.graded)}', label: 'Graded', tone: Tone.success),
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
    final group = _group(w);
    final submitted = parseTime(w['submitted_at']);
    return PersonTile(
      asMap(w['student']),
      subtitle: group == _Filter.missing
          ? 'Not turned in'
          : joinText([
              if (w['status'] == 'late') 'Late',
              if (submitted == null) 'Turned in' else momentText(submitted),
            ]),
      end: WorkPill(
        group == _Filter.toGrade ? 'to_grade' : w['status'],
        score: w['score'],
        points: _assignment['points'],
      ),
      onTap: group == _Filter.missing ? null : () => _grade(w),
    );
  }
}

/// Closes with true after the grade is saved.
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

  @override
  void dispose() {
    _score.dispose();
    _feedback.dispose();
    super.dispose();
  }

  /// Some phones have a comma on the number keyboard.
  static num? _number(String text) => num.tryParse(text.trim().replaceAll(',', '.'));

  String? _checkScore(String text) {
    final score = _number(text);
    return score == null || score < 0 || score > widget.points ? 'Enter a score from 0 to ${numberText(widget.points)}.' : null;
  }

  Future<void> _save() async {
    final ok = await send(
      () => Api.instance.post('/submissions/${widget.work['id']}/grade', {
        'score': _number(_score.text),
        'feedback': _feedback.text.trim(),
      }),
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final links = AttachedLinks.of(widget.work);
    final note = textOr(widget.work['note_to_teacher']);
    return SheetForm(
      action: 'Save grade',
      onSubmit: _save,
      busy: busy,
      problem: problem,
      children: [
        if (!links.isEmpty) links,
        if (note.isNotEmpty) QuoteBox(note, from: 'Note from the student'),
        AppField(
          controller: _score,
          label: 'Score out of ${numberText(widget.points)}',
          hint: '0–${numberText(widget.points)}',
          check: _checkScore,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        ),
        AppField(
          controller: _feedback,
          label: 'Feedback (optional)',
          hint: 'What went well, and what is next?',
          lines: 3,
          capitals: TextCapitalization.sentences,
        ),
      ],
    );
  }
}
