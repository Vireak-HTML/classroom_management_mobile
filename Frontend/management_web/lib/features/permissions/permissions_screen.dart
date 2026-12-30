import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/table.dart';
import '../staff/staff_api.dart';
import 'permissions_api.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> with ApiScreen {
  static const _scopes = {
    'own_branch': 'Own branch',
    'view_only': 'View only',
    'all_branches': 'All branches',
    'none': 'No access',
  };

  List<Map<String, dynamic>> _permissions = [];
  int _managers = 0;

  /// The Branch Manager scope the user picked per permission but has not saved yet.
  final Map<String, String> _changes = {};

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final [permissions, staff] = await Future.wait([api.getRolesPermissions(), api.getStaff()]);
    return () {
      _permissions = permissions;
      _changes.clear();
      _managers = staff.where((s) => s['role'] == 'branch_manager').length;
    };
  }

  static String _savedScope(Map<String, dynamic> p) =>
      asBool(p['branch_manager_allowed']) ? textOr(p['branch_manager_scope'], 'own_branch') : 'none';

  void _setScope(Map<String, dynamic> p, String scope) {
    final key = '${p['permission_key']}';
    setState(() {
      if (scope == _savedScope(p)) {
        _changes.remove(key);
      } else {
        _changes[key] = scope;
      }
    });
  }

  void _save() => submit(() async {
        final saved = await ApiService.instance.updateRolesPermissions([
          for (final e in _changes.entries)
            {
              'permission_key': e.key,
              'branch_manager_allowed': e.value != 'none',
              'branch_manager_scope': e.value,
            },
        ]);
        if (!mounted) return;
        setState(() {
          _permissions = saved;
          _changes.clear();
        });
      }, success: 'Permissions saved.');

  @override
  Widget build(BuildContext context) {
    final canEdit = ApiService.instance.isDirector;
    return AppPage(
      title: 'Roles & Permissions',
      subtitle: canEdit ? 'Decide what each web role can see and do' : 'What each web role can see and do',
      actions: [
        if (canEdit) AppButton('Save changes', busy: busy, onPressed: _changes.isEmpty ? null : _save),
      ],
      child: content(
        () => AppStack(
          children: [
            AppGrid(
              minWidth: 320,
              children: [
                _roleCard(
                  'School Director',
                  'Oversees every branch. Full access, and the only role that approves requests and changes permissions.',
                  const [AppPill('All branches')],
                ),
                _roleCard(
                  'Branch Manager',
                  'Runs one branch. Sees only that branch, adds its teachers and staff, and sends requests such as leave and budget to the Director.',
                  [
                    const AppPill('Own branch only', tone: Tone.warning),
                    if (canEdit) AppPill(plural(_managers, 'user'), tone: Tone.success),
                  ],
                ),
              ],
            ),
            AppSection(
              title: 'Permissions',
              child: AppTable(
                caption: 'Permissions',
                columns: const [
                  AppColumn('Permission', flex: 4),
                  AppColumn('School Director', flex: 3),
                  AppColumn('Branch Manager', flex: 3),
                ],
                empty: 'No permissions are set up yet.',
                rows: [
                  for (final p in _permissions)
                    AppRow([
                      textOr(p['label']),
                      _scopeCell(asBool(p['director_allowed']) ? '${p['director_scope']}' : 'none'),
                      canEdit ? _scopeMenu(p) : _scopeCell(_savedScope(p)),
                    ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scopeCell(String scope) =>
      scope == 'none' ? Text(_scopes[scope]!, style: AppText.muted) : AppPill(_scopes[scope] ?? scope);

  Widget _scopeMenu(Map<String, dynamic> p) {
    final scope = _changes['${p['permission_key']}'] ?? _savedScope(p);
    return Semantics(
      label: 'Branch Manager: ${textOr(p['label'])}',
      child: DropdownButton<String>(
        value: scope,
        isDense: true,
        underline: const SizedBox(),
        borderRadius: BorderRadius.circular(8),
        style: AppText.body.copyWith(fontFamily: 'Roboto'),
        items: [
          for (final s in _scopes.entries)
            // Managers never get every branch, but an older setting may still say so.
            if (s.key != 'all_branches' || scope == s.key) DropdownMenuItem(value: s.key, child: Text(s.value)),
        ],
        onChanged: busy ? null : (scope) => _setScope(p, scope!),
      ),
    );
  }

  Widget _roleCard(String title, String description, List<Widget> pills) => AppSection(
        title: title,
        note: description,
        child: Wrap(spacing: 8, runSpacing: 8, children: pills),
      );
}
