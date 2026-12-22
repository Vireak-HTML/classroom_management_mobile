import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/attachment.dart';
import '../../widgets/loads.dart';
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
    if (_file == null && link.isEmpty) return showMessage(context, 'Upload a file or paste a Google Doc link.');
    if (link.isNotEmpty && !isWebLink(link)) return showMessage(context, 'The link must start with https://');
    final ok = await run(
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
    return AppPage(
      title: submission == null ? 'Submit Work' : 'Your Work',
      onRefresh: submission == null ? null : reload,
      bottom: !loaded || closed || submission?['status'] == 'graded'
          ? null
          : submission == null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (overdue) ...[
                      Text('This will be marked as late.', style: TextStyle(fontSize: 13, color: context.colors.warning)),
                      const SizedBox(height: 8),
                    ],
                    AppButton('Submit work', busy: busy, onPressed: _submit),
                  ],
                )
              : AppButton('Unsubmit', secondary: true, busy: busy, onPressed: _unsubmit),
      children: content(() {
        final instructions = textOr(_assignment['instructions']);
        final hasFiles = textOr(_assignment['attachment_url']).isNotEmpty || textOr(_assignment['google_doc_url']).isNotEmpty;
        return [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        textOr(_assignment['title']),
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: context.colors.onSurface),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Note('${numberText(_assignment['points'])} pts'),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  overdue ? 'Overdue · was ${dueText(_assignment['due_at']).replaceFirst('Due', 'due')}' : dueText(_assignment['due_at']),
                  style: TextStyle(fontSize: 13, color: overdue ? context.colors.danger : context.colors.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                Note(widget.className),
                if (instructions.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(instructions, style: TextStyle(fontSize: 14, height: 1.5, color: context.colors.onSurface)),
                ],
              ],
            ),
          ),
          if (hasFiles) ...[
            const SectionLabel('From your teacher'),
            AttachedLinks(fileUrl: _assignment['attachment_url'], linkUrl: _assignment['google_doc_url']),
          ],
          const SectionLabel('Your work'),
          if (submission != null)
            ..._submitted(submission)
          else if (closed)
            const Note('This assignment is closed. Your teacher does not accept late work for it.')
          else ...[
            FileAttachment(url: _file, onChanged: (url) => setState(() => _file = url)),
            AppField(
              controller: _link,
              label: 'Or paste a Google Doc link',
              hint: 'https://docs.google.com/…',
              keyboard: TextInputType.url,
            ),
            const Note('Share the document so that your teacher can open it.'),
            AppField(
              controller: _note,
              label: 'Note to teacher (optional)',
              hint: 'Anything your teacher should know?',
              lines: 3,
              capitals: TextCapitalization.sentences,
            ),
          ],
        ];
      }),
    );
  }

  List<Widget> _submitted(Json submission) {
    final at = parseTime(submission['submitted_at']);
    final feedback = textOr(submission['feedback']);
    final note = textOr(submission['note_to_teacher']);
    return [
      AppCard(
        child: Row(
          children: [
            Expanded(child: Note(at == null ? 'Submitted' : 'Submitted ${midSentence(momentText(at))}')),
            switch (submission['status']) {
              'graded' => Pill(
                  submission['score'] == null
                      ? 'Graded'
                      : '${numberText(submission['score'])}/${numberText(_assignment['points'])}',
                  tone: Tone.success,
                ),
              'late' => const Pill('Late', tone: Tone.warning),
              _ => const Pill('Turned in'),
            },
          ],
        ),
      ),
      AttachedLinks(fileUrl: submission['file_url'], linkUrl: submission['google_doc_url']),
      if (note.isNotEmpty) Note('Your note: $note'),
      if (feedback.isNotEmpty) ...[
        const SectionLabel('Feedback'),
        AppCard(
          color: context.colors.track,
          child: Text(feedback, style: TextStyle(fontSize: 14, height: 1.5, color: context.colors.onSurface)),
        ),
      ],
    ];
  }
}
