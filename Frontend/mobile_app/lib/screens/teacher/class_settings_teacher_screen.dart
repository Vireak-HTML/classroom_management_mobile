import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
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

  /// Returns whether it was saved. If not, the switch goes back.
  Future<bool> _set(String key, bool value) async {
    final before = _class;
    setState(() => _class = {..._class, key: value});
    final ok = await run(() => Api.instance.patch(_path, {key: value}));
    if (!ok && mounted) setState(() => _class = before);
    return ok;
  }

  Future<void> _edit() async {
    await push<void>(context, ClassFormScreen(schoolClass: _class));
    if (mounted) await run(() async => _class = asMap(asMap(await Api.instance.get('$_path/overview'))['class']));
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
    if (await _set('is_archived', !archived) && mounted) {
      showMessage(context, archived ? 'Class is active again.' : 'Class archived.');
    }
  }

  Future<void> _delete() async {
    if (!await confirm(
      context,
      title: 'Delete ${_class['name']}?',
      message: "This removes its assignments, grades, attendance and materials for everyone. It can't be undone.",
      action: 'Delete',
    )) {
      return;
    }
    if (await run(() => Api.instance.delete(_path)) && mounted) popWith(context, 'Class deleted.', true);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Class Settings',
        children: [
          ListCard(
            children: [
              RowTile(
                title: textOr(_class['name']),
                subtitle: joinText([_class['room'], scheduleText(_class)]),
                value: 'Edit',
                onTap: _edit,
              ),
            ],
          ),
          const SectionTitle('Join code'),
          JoinCodeCard(code: _class['class_code']),
          const SectionTitle('Students', subtitle: 'The first two are the starting choice for each new assignment.'),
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
          const SectionTitle('Close this class'),
          ListCard(
            children: [
              RowTile(
                title: asBool(_class['is_archived']) ? 'Make class active again' : 'Archive class',
                onTap: busy ? null : _archive,
              ),
              RowTile(title: 'Delete class', titleColor: context.colors.danger, onTap: busy ? null : _delete),
            ],
          ),
        ],
      );
}
