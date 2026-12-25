import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/attachment.dart';
import '../../widgets/ui.dart';

/// One assignment as its student sees it: the task, and turning it in or taking it back.
class SubmitWorkScreen extends StatefulWidget {
  const SubmitWorkScreen({required this.id, required this.className, super.key});

  final int id;
  final String className;

  @override
  State<SubmitWorkScreen> createState() => _SubmitWorkScreenState();
}

class _SubmitWorkScreenState extends State<SubmitWorkScreen> with Loads, Busy {
  final _link = TextEditingController();
  final _note = TextEditingController();
  Json _assignment = {};
  String? _file;

  @override
  void dispose() {
    _link.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Future<VoidCallback> fetch() async {
    final assignment = asMap(await Api.instance.get('/assignments/${widget.id}'));
    return () => _assignment = assignment;
  }

  Future<void> _submit() async {
    final link = _link.text.trim();
    final ok = await send(
      () => Api.instance.post('/assignments/${widget.id}/submit', {
        'file_url': _file,
        'google_doc_url': link.isEmpty ? null : link,
        'note_to_teacher': _note.text.trim(),
      }),
    );
    if (ok && mounted) popWith(context, 'Work submitted.');
  }

  Future<void> _unsubmit() async {
    final sure = await confirm(
      context,
      title: 'Unsubmit this work?',
      message: 'Your teacher will no longer see it. If you submit again after the due date it is marked as late.',
      action: 'Unsubmit',
      cancel: 'Keep it',
    );
    if (!sure || !await run(() => Api.instance.delete('/assignments/${widget.id}/submit')) || !mounted) return;
    showMessage(context, 'Work taken back. You can submit it again.');
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    final submission = ownSubmission(_assignment);
    final overdue = workStatus(_assignment) == 'missing';
    final closed = overdue && !asBool(_assignment['allow_late_submissions']);
    final canSubmit = loaded && submission == null && !closed;
    return AppForm(
      guard: canSubmit,
      onSubmit: _submit,
      child: AppPage(
        title: submission == null ? 'Submit Work' : 'Your Work',
        subtitle: widget.className,
        onRefresh: canSubmit ? null : reload,
        bottom: canSubmit
            ? FormActions(
                action: 'Submit work',
                busy: busy,
                problem: problem,
                notice: overdue ? 'This will be marked as late.' : null,
              )
            : submission != null && submission['status'] != 'graded'
                ? AppButton('Unsubmit', secondary: true, busy: busy, onPressed: _unsubmit)
                : null,
        children: content(() {
          final links = AttachedLinks.of(_assignment, fileKey: 'attachment_url');
          return [
            _task(overdue: overdue),
            if (!links.isEmpty) ...[const SectionTitle('From your teacher'), links],
            const SectionTitle('Your work'),
            if (submission != null)
              ..._submitted(submission)
            else if (closed)
              const Notice('This assignment is closed. Your teacher does not accept late work for it.')
            else
              ..._fields(),
          ];
        }),
      ),
    );
  }

  Widget _task({required bool overdue}) {
    final instructions = textOr(_assignment['instructions']);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.xs,
        children: [
          Text(textOr(_assignment['title']), style: context.text.titleLarge),
          Note(
            joinText([workDueText(_assignment), '${numberText(_assignment['points'])} points']),
            color: overdue ? context.colors.danger : null,
          ),
          if (instructions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(instructions, style: context.text.bodyLarge),
            ),
        ],
      ),
    );
  }

  List<Widget> _fields() => [
        FileAttachment(url: _file, onChanged: (url) => setState(() => _file = url)),
        AppField(
          controller: _link,
          label: 'Or paste a Google Doc link',
          hint: 'https://docs.google.com/…',
          help: 'Share the document so that your teacher can open it.',
          check: (text) => text.isEmpty && _file == null ? 'Upload a file or paste a Google Doc link.' : checkLink(text),
          keyboard: TextInputType.url,
        ),
        AppField(
          controller: _note,
          label: 'Note to teacher (optional)',
          hint: 'Anything your teacher should know?',
          lines: 3,
          capitals: TextCapitalization.sentences,
        ),
      ];

  List<Widget> _submitted(Json submission) {
    final at = parseTime(submission['submitted_at']);
    final feedback = textOr(submission['feedback']);
    final note = textOr(submission['note_to_teacher']);
    final links = AttachedLinks.of(submission);
    return [
      ListCard(
        children: [
          RowTile(
            title: 'Submitted',
            subtitle: at == null ? null : momentText(at),
            end: WorkPill(submission['status'], score: submission['score'], points: _assignment['points']),
          ),
        ],
      ),
      if (feedback.isNotEmpty) QuoteBox(feedback, from: 'Feedback'),
      if (!links.isEmpty) links,
      if (note.isNotEmpty) QuoteBox(note, from: 'Your note'),
    ];
  }
}
