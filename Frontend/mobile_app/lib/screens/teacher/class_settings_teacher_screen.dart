import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import 'class_form_screen.dart';

/// Closes with true after the class is deleted.
class ClassSettingsTeacherScreen extends StatefulWidget {
  const ClassSettingsTeacherScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<ClassSettingsTeacherScreen> createState() => _ClassSettingsTeacherScreenState();
}

class _ClassSettingsTeacherScreenState extends State<ClassSettingsTeacherScreen> with Busy {
  late Json _class = widget.schoolClass;

  String get _path => '/classes/${_class['id']}';

  Future<void> _set(String key, bool value) async {
    final before = _class;
    setState(() => _class = {..._class, key: value});
    if (!await run(() => Api.instance.patch(_path, {key: value})) && mounted) setState(() => _class = before);
  }

  Future<void> _edit() async {
    await push<void>(context, ClassFormScreen(schoolClass: _class));
    await run(() async => _class = asMap(asMap(await Api.instance.get('$_path/overview'))['class']));
  }

  Future<void> _archive() async {
    final archived = asBool(_class['is_archived']);
    if (!archived &&
        !await confirm(
          context,
          title: 'Archive this class?',
          message: 'It moves out of your lists and nobody can join it. You can bring it back at any time.',
          action: 'Archive',
          danger: false,
        )) {
      return;
    }
    await _set('is_archived', !archived);
    if (mounted) showMessage(context, asBool(_class['is_archived']) ? 'Class archived.' : 'Class is active again.');
  }

  Future<void> _delete() async {
    if (!await confirm(
      context,
      title: 'Delete ${_class['name']}?',
      message: 'This removes its assignments, grades, attendance and materials for everyone. It can\'t be undone.',
      action: 'Delete',
    )) {
      return;
    }
    if (await run(() => Api.instance.delete(_path)) && mounted) popWith(context, 'Class deleted.', true);
  }

  @override
  Widget build(BuildContext context) {
    final danger = context.colors.danger;
    return AppPage(
      title: 'Class Settings',
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: RowTile(
            title: textOr(_class['name']),
            subtitle: [textOr(_class['room']), timeRange(_class['starts_at'], _class['ends_at'])].where((t) => t.isNotEmpty).join(' · '),
            value: 'Edit',
            onTap: _edit,
          ),
        ),
        const SectionLabel('Join code'),
        JoinCodeCard(code: _class['class_code']),
        const SectionLabel('Students'),
        ListCard(
          children: [
            for (final (key, title) in const [
              ('allow_late_submissions', 'Allow late submissions'),
              ('notify_on_assignments', 'Notify on new assignments'),
              ('show_grades_to_students', 'Show grades to students'),
            ])
              SwitchRow(title: title, value: asBool(_class[key]), onChanged: busy ? null : (v) => _set(key, v)),
          ],
        ),
        const Note('The first two are the starting choice for each new assignment.'),
        const SectionLabel('Danger zone'),
        ListCard(
          children: [
            RowTile(
              title: asBool(_class['is_archived']) ? 'Make class active again' : 'Archive class',
              titleColor: danger,
              onTap: busy ? null : _archive,
            ),
            RowTile(title: 'Delete class', titleColor: danger, onTap: busy ? null : _delete),
          ],
        ),
      ],
    );
  }
}

/// The code students type to join, with a copy button.
class JoinCodeCard extends StatelessWidget {
  const JoinCodeCard({required this.code, super.key});

  final Object? code;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SelectableText(
                  codeText(code),
                  style: TextStyle(fontSize: 24, letterSpacing: 5, fontWeight: FontWeight.w500, color: context.colors.primaryText),
                ),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: codeText(code)));
                if (context.mounted) showMessage(context, 'Join code copied.');
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: context.colors.primaryText,
                side: BorderSide(color: context.colors.primaryText),
              ),
              child: const Text('Copy'),
            ),
          ],
        ),
      );
}
