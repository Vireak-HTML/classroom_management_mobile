import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorBranchPermissionsScreen extends StatefulWidget {
  const DirectorBranchPermissionsScreen({super.key});

  @override
  State<DirectorBranchPermissionsScreen> createState() => _DirectorBranchPermissionsScreenState();
}

class _DirectorBranchPermissionsScreenState extends State<DirectorBranchPermissionsScreen>
    with ApiScreen, BranchTabScreen {
  List<Map<String, dynamic>> _permissions = [];

  /// Switches the user has flipped but not saved yet.
  final Map<String, bool> _changes = {};

  @override
  Future<VoidCallback> fetchTab(int id) async {
    final permissions = await ApiService.instance.getBranchPermissions(id);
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
        final saved = await ApiService.instance.updateBranchPermissions(branchId!, Map.of(_changes));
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
      final saved = await ApiService.instance.resetBranchPermissions(branchId!);
      if (mounted) setState(() => _store(saved));
    }, success: 'Permissions reset to default.');
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = ApiService.instance.can('manage_roles_permissions');
    final overridden = _permissions.any((p) => asBool(p['is_override']));
    return DirectorBranchPage(
      tab: 'Permissions',
      branchId: branchId,
      branchName: branchName,
      child: content(
        () => DirectorCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const DirectorHeading('What the Branch Manager can do here'),
                  if (overridden)
                    const DirectorPill(
                      text: 'Overrides the default role',
                      bgColor: DirectorColors.amberBg,
                      textColor: DirectorColors.amberText,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              for (final p in _permissions) ...[
                DirectorCheckRow(
                  label: textOr(p['label']),
                  value: _changes['${p['permission_key']}'] ?? asBool(p['allowed']),
                  onChanged: canEdit && !busy ? (v) => _toggle(p, v) : null,
                ),
                const Divider(height: 1, color: DirectorColors.divider),
              ],
              const SizedBox(height: 18),
              if (canEdit)
                Row(
                  children: [
                    DirectorButton(
                      busy ? 'Saving...' : 'Save permissions',
                      onPressed: busy || _changes.isEmpty ? null : _save,
                    ),
                    const SizedBox(width: 10),
                    DirectorButton.soft('Reset to default', onPressed: busy || !overridden ? null : _reset),
                  ],
                )
              else
                const Text('Only the School Director can change these.', style: kMutedStyle),
            ],
          ),
        ),
      ),
    );
  }
}
