import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/pill.dart';
import 'branch_page.dart';
import 'branches_api.dart';

class BranchPermissionsScreen extends StatefulWidget {
  final int branchId;

  const BranchPermissionsScreen({super.key, required this.branchId});

  @override
  State<BranchPermissionsScreen> createState() => _BranchPermissionsScreenState();
}

class _BranchPermissionsScreenState extends State<BranchPermissionsScreen> with ApiScreen, BranchScreen {
  List<Map<String, dynamic>> _permissions = [];

  /// Switches the user has flipped but not saved yet.
  final Map<String, bool> _changes = {};

  @override
  int get branchId => widget.branchId;

  @override
  Future<VoidCallback> fetchTab() async {
    final permissions = await ApiService.instance.getBranchPermissions(branchId);
    return () => _store(permissions);
  }

  void _store(List<Map<String, dynamic>> permissions) {
    _permissions = permissions;
    _changes.clear();
  }

  void _toggle(Map<String, dynamic> p, bool value) {
    final key = '${p['permission_key']}';
    setState(() {
      if (value == asBool(p['allowed'])) {
        _changes.remove(key);
      } else {
        _changes[key] = value;
      }
    });
  }

  Future<void> _save() => submit(() async {
        final saved = await ApiService.instance.updateBranchPermissions(branchId, Map.of(_changes));
        if (mounted) setState(() => _store(saved));
      }, success: 'Permissions saved.');

  Future<void> _reset() async {
    final confirmed = await confirmAction(
      context,
      title: 'Reset to default?',
      message: '$branchName will go back to the default Branch Manager permissions.',
      action: 'Reset',
    );
    if (!confirmed) return;
    await submit(() async {
      final saved = await ApiService.instance.resetBranchPermissions(branchId);
      if (mounted) setState(() => _store(saved));
    }, success: 'Permissions reset to default.');
  }

  @override
  Widget build(BuildContext context) => branchPage(
        tab: '/permissions',
        child: () {
          final canEdit = ApiService.instance.can('manage_roles_permissions');
          // A manager may only give up permissions. The server refuses the rest too.
          final isDirector = ApiService.instance.isDirector;
          final overridden = _permissions.any((p) => asBool(p['is_override']));
          return AppSection(
            title: 'What the Branch Manager can do here',
            note: !canEdit
                ? 'Only the School Director can change these.'
                : isDirector
                    ? null
                    : 'You can turn off what your branch doesn’t need. Only the School Director can turn it on again.',
            trailing: overridden ? const AppPill('Differs from the default role', tone: Tone.warning) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final p in _permissions) ...[
                  AppCheckRow(
                    label: textOr(p['label']),
                    value: _changes['${p['permission_key']}'] ?? asBool(p['allowed']),
                    onChanged: canEdit && !busy && (isDirector || asBool(p['allowed'])) ? (v) => _toggle(p, v) : null,
                  ),
                  const Divider(),
                ],
                if (canEdit) ...[
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      AppButton('Save permissions', busy: busy, onPressed: _changes.isEmpty ? null : _save),
                      if (isDirector)
                        AppButton.soft('Reset to default', onPressed: busy || !overridden ? null : _reset),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      );
}
