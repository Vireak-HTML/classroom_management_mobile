import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';

/// Asks before the account of [name] is deleted, and who of the [colleagues] takes over their classes
/// if they have any. Returns null when cancelled.
Future<({int? newTeacherId})?> showDeleteStaffDialog(
  BuildContext context, {
  required String name,
  required int classes,
  required List<Map<String, dynamic>> colleagues,
}) =>
    showAppDialog<({int? newTeacherId})>(
      context,
      (_) => _DeleteStaffDialog(name: name, classes: classes, colleagues: colleagues),
    );

class _DeleteStaffDialog extends StatefulWidget {
  final String name;
  final int classes;
  final List<Map<String, dynamic>> colleagues;

  const _DeleteStaffDialog({required this.name, required this.classes, required this.colleagues});

  @override
  State<_DeleteStaffDialog> createState() => _DeleteStaffDialogState();
}

class _DeleteStaffDialogState extends State<_DeleteStaffDialog> {
  int? _newTeacherId;

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: 'Delete this account?',
        action: 'Delete account',
        danger: true,
        onSubmit: () => Navigator.of(context).pop((newTeacherId: _newTeacherId)),
        children: [
          Text(
            '${widget.name} can no longer sign in, and the messages they sent are deleted. Grades, attendance and '
            'announcements stay. This cannot be undone.',
            style: AppText.body,
          ),
          if (widget.classes > 0)
            AppDropdown<int>(
              label: 'New teacher for ${plural(widget.classes, 'class', 'classes')}',
              value: _newTeacherId,
              required: true,
              hint: widget.colleagues.isEmpty ? 'Add another teacher to this branch first' : 'Choose',
              items: [for (final t in widget.colleagues) (value: asInt(t['id'])!, label: textOr(t['name']))],
              onChanged: (v) => setState(() => _newTeacherId = v),
            ),
        ],
      );
}
