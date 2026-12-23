import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../services/files.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import 'class_settings_teacher_screen.dart';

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

  Future<void> _invite() async {
    final emails = _emails.text.split(RegExp(r'[\s,;]+')).where((e) => e.isNotEmpty).toList();
    if (emails.isEmpty || emails.any((e) => !e.contains('@'))) {
      return showMessage(context, 'Enter one or more email addresses, separated by commas.');
    }
    Json? result;
    await run(() async => result = asMap(await Api.instance.post('$_path/invites', {'emails': emails})));
    if (result == null || !mounted) return;
    _emails.clear();
    await _showResult([
      ..._lines(result!),
      if (_count(result!, 'invited') > 0) '${plural(_count(result!, 'invited'), 'invite email')} sent to people without an account.',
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
    // Ready to send, at most as many as one invite accepts.
    if (unknown.isNotEmpty) _emails.text = unknown.take(20).join(', ');
    await _showResult([
      ..._lines(result!),
      if (unknown.isNotEmpty)
        '${plural(unknown.length, 'address has', 'addresses have')} no account and nobody was emailed. '
            'Send an invite to add them, up to 20 at a time.',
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
        if (_count(result, 'skipped') > 0) '${_count(result, 'skipped')} skipped, because the address belongs to a staff account.',
      ];

  Future<void> _showResult(List<String> lines) => showSheet<void>(
        context,
        title: 'Done',
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final line in lines) Padding(padding: const EdgeInsets.only(bottom: 10), child: Note(line)),
            const SizedBox(height: 6),
            AppButton('OK', onPressed: () => Navigator.pop(context)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Add Students',
        bottom: AppButton('Send invite', busy: busy, onPressed: _invite),
        children: [
          const SectionLabel('Join code'),
          JoinCodeCard(code: widget.schoolClass['class_code']),
          const Note('Students open ClassMaster, tap + under Classes and enter this code.'),
          const SectionLabel('Invite by email'),
          AppField(
            controller: _emails,
            label: 'Student emails',
            hint: 'student@school.edu, …',
            keyboard: TextInputType.emailAddress,
            lines: 2,
          ),
          const Note('People with an account are added right away. Everyone else gets an email with the code. Up to 20 at a time.'),
          ListCard(
            children: [
              RowTile(title: 'Import from CSV', onTap: busy ? null : _import),
              RowTile(title: 'Add everyone from another class', onTap: busy ? null : _copyFromClass),
            ],
          ),
        ],
      );
}
