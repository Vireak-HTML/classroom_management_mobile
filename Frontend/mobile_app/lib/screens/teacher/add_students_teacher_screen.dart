import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../services/files.dart';
import '../../widgets/ui.dart';

/// As many as one invite accepts.
const _maxInvites = 20;

List<String> _split(String text) => text.split(RegExp(r'[\s,;]+')).where((e) => e.isNotEmpty).toList();

class AddStudentsTeacherScreen extends StatefulWidget {
  const AddStudentsTeacherScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<AddStudentsTeacherScreen> createState() => _AddStudentsTeacherScreenState();
}

class _AddStudentsTeacherScreenState extends State<AddStudentsTeacherScreen> with Busy {
  final _emails = TextEditingController();

  String get _path => '/classes/${widget.schoolClass['id']}';

  @override
  void dispose() {
    _emails.dispose();
    super.dispose();
  }

  static String? _checkEmails(String text) {
    final emails = _split(text);
    if (emails.isEmpty) return 'Enter one or more email addresses, separated by commas.';
    if (emails.length > _maxInvites) return 'Enter at most $_maxInvites addresses at a time.';
    final wrong = emails.where((e) => checkEmail(e) != null).firstOrNull;
    return wrong == null ? null : '"$wrong" is not an email address.';
  }

  Future<void> _invite() async {
    Json result = {};
    final ok = await send(
      () async => result = asMap(await Api.instance.post('$_path/invites', {'emails': _split(_emails.text)})),
    );
    if (!ok || !mounted) return;
    final invited = _count(result, 'invited');
    final notEmailed = [for (final e in result['not_emailed'] as List? ?? const []) '$e'].join(', ');
    _emails.text = notEmailed; // ready to try again
    await _showResult([
      ..._lines(result),
      if (invited > 0) '${plural(invited, 'invite email')} sent to people without an account.',
      if (notEmailed.isNotEmpty)
        'The invite email could not be sent to $notEmailed. Ask them to create a student account and enter the join code.',
    ]);
  }

  Future<void> _import() async {
    Json? result;
    await run(() async {
      final file = await Files.instance.pick(types: const ['csv', 'txt']);
      if (file == null) return;
      result = asMap(await Api.instance.sendFile('$_path/students/import', field: 'file', name: file.name, bytes: file.bytes));
    });
    if (result == null || !mounted) return;
    final unknown = [for (final e in result!['not_registered'] as List? ?? const []) '$e'];
    if (unknown.isNotEmpty) _emails.text = unknown.take(_maxInvites).join(', '); // ready to send
    await _showResult([
      ..._lines(result!),
      if (unknown.isNotEmpty)
        '${plural(unknown.length, 'address has', 'addresses have')} no account and nobody was emailed. '
            'Send an invite to add them, up to $_maxInvites at a time.',
    ]);
  }

  Future<void> _copyFromClass() async {
    List<Json>? classes;
    await run(() async => classes = asMaps(await Api.instance.get('/classes')));
    if (classes == null || !mounted) return;
    final options = {
      for (final c in classes!)
        if (c['id'] != widget.schoolClass['id'] && (asInt(c['students_count']) ?? 0) > 0)
          asInt(c['id'])!: '${c['name']} (${plural(asInt(c['students_count'])!, 'student')})',
    };
    if (options.isEmpty) return showMessage(context, 'You have no other class with students.');
    final id = await choose(context, title: 'Add everyone from', options: options);
    if (id == null) return;
    var count = 0;
    final ok = await run(() async {
      final roster = asMap(await Api.instance.get('/classes/$id/students'));
      final ids = [for (final s in asMaps(roster['students'])) s['id']];
      await Api.instance.post('$_path/students', {'student_ids': ids});
      count = ids.length;
    });
    if (ok && mounted) await _showResult(['${plural(count, 'student')} from that class added.']);
  }

  static int _count(Json result, String key) => (result[key] as List?)?.length ?? 0;

  static List<String> _lines(Json result) => [
        if (_count(result, 'enrolled') > 0) '${plural(_count(result, 'enrolled'), 'student')} added to the class.',
        if (_count(result, 'skipped') > 0) '${_count(result, 'skipped')} skipped, because the address belongs to staff or to another branch.',
      ];

  Future<void> _showResult(List<String> lines) => showSheet<void>(
        context,
        title: 'Done',
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.m,
          children: [
            for (final line in lines) Note(line),
            AppButton('OK', onPressed: () => Navigator.pop(context)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => FormPage(
        title: 'Add Students',
        subtitle: textOr(widget.schoolClass['name']),
        action: 'Send invite',
        onSubmit: _invite,
        busy: busy,
        problem: problem,
        guard: false,
        children: [
          const SectionTitle('Join code', subtitle: 'Students tap Join a class in ClassMaster and enter this code.'),
          JoinCodeCard(code: widget.schoolClass['class_code']),
          const SectionTitle('Invite by email'),
          AppField(
            controller: _emails,
            label: 'Student emails',
            hint: 'student@school.edu, …',
            help: 'People with an account are added right away. Everyone else gets an email with the code. '
                'Up to $_maxInvites at a time.',
            check: _checkEmails,
            keyboard: TextInputType.emailAddress,
            lines: 2,
          ),
          const SectionTitle('Other ways'),
          ListCard(
            children: [
              RowTile(title: 'Import from CSV', onTap: busy ? null : _import),
              RowTile(title: 'Add everyone from another class', onTap: busy ? null : _copyFromClass),
            ],
          ),
        ],
      );
}
