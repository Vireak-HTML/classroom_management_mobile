import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorRolesPermissionsScreen extends StatefulWidget {
  const DirectorRolesPermissionsScreen({super.key});

  @override
  State<DirectorRolesPermissionsScreen> createState() => _DirectorRolesPermissionsScreenState();
}

class _DirectorRolesPermissionsScreenState extends State<DirectorRolesPermissionsScreen> with ApiScreen {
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

  String _scope(Map<String, dynamic> p) => _changes['${p['permission_key']}'] ?? _savedScope(p);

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

  void _toggle(Map<String, dynamic> p) {
    // Turning a permission back on restores the scope it had.
    final saved = _savedScope(p);
    _setScope(p, _scope(p) != 'none' ? 'none' : (saved == 'none' ? 'own_branch' : saved));
  }

  Future<void> _save() async {
    await submit(() async {
      final saved = await ApiService.instance.updateRolesPermissions([
        for (final e in _changes.entries)
          {
            'permission_key': e.key,
            'branch_manager_allowed': e.value != 'none',
            'branch_manager_scope': e.value,
          },
      ]);
      if (mounted) {
        setState(() {
          _permissions = saved;
          _changes.clear();
        });
      }
    }, success: 'Permissions saved.');
  }

  static String _scopeLabel(String? scope) => switch (scope) {
        'all_branches' => 'All branches',
        'own_branch' => 'Own branch',
        'view_only' => 'View only',
        _ => textOr(scope),
      };

  @override
  Widget build(BuildContext context) {
    final canEdit = ApiService.instance.isDirector;
    return DirectorShell(
      activeNav: 'Roles & Permissions',
      title: 'Roles & Permissions',
      subtitle: canEdit ? 'Decide what each web role can see and do' : 'What each web role can see and do',
      headerAction: canEdit
          ? DirectorButton(
              busy ? 'Saving...' : 'Save changes',
              onPressed: busy || _changes.isEmpty ? null : _save,
            )
          : null,
      child: content(
        () => Column(
          children: [
            DirectorCardRow(
              children: [
                _roleCard(
                  'School Director',
                  'Oversees every branch. Full access, and the only role that approves requests and changes permissions.',
                  const [
                    DirectorPill(
                      text: 'All branches',
                      bgColor: DirectorColors.chipBlueBg,
                      textColor: DirectorColors.primaryBlue,
                    ),
                  ],
                ),
                _roleCard(
                  'Branch Manager',
                  'Runs one branch. Sees only that branch, and sends hiring, leave and budget requests to the Director.',
                  [
                    const DirectorPill(
                      text: 'Own branch only',
                      bgColor: DirectorColors.amberBg,
                      textColor: DirectorColors.amberText,
                    ),
                    if (canEdit)
                      DirectorPill(
                        text: plural(_managers, 'user'),
                        bgColor: DirectorColors.greenBg,
                        textColor: DirectorColors.greenText,
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DirectorHeading('Permissions'),
                  const SizedBox(height: 16),
                  DirectorTable(
                    columns: const [
                      (label: 'Permission', flex: 4),
                      (label: 'School Director', flex: 3),
                      (label: 'Branch Manager', flex: 3),
                    ],
                    emptyMessage: 'No permissions are set up yet.',
                    rows: [
                      for (final p in _permissions)
                        DirectorTableRow([
                          Text(textOr(p['label']), style: kCellStyle),
                          Row(
                            children: [
                              DirectorCheckbox(checked: asBool(p['director_allowed'])),
                              const SizedBox(width: 10),
                              if (asBool(p['director_allowed'])) _scopePill(p['director_scope'] as String?),
                            ],
                          ),
                          _managerCell(p, canEdit && !busy),
                        ]),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _managerCell(Map<String, dynamic> p, bool canEdit) {
    final scope = _scope(p);
    final pill = _scopePill(scope);
    return Row(
      children: [
        DirectorCheckbox(checked: scope != 'none', onTap: canEdit ? () => _toggle(p) : null),
        const SizedBox(width: 10),
        if (scope != 'none')
          canEdit
              ? Tooltip(
                  message: 'Switch between "Own branch" and "View only"',
                  child: InkWell(
                    onTap: () => _setScope(p, scope == 'view_only' ? 'own_branch' : 'view_only'),
                    borderRadius: BorderRadius.circular(12),
                    child: pill,
                  ),
                )
              : pill,
      ],
    );
  }

  Widget _scopePill(String? scope) => DirectorPill(
        text: _scopeLabel(scope),
        bgColor: DirectorColors.chipBlueBg,
        textColor: DirectorColors.primaryBlue,
      );

  Widget _roleCard(String title, String description, List<Widget> pills) => DirectorCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DirectorHeading(title),
            const SizedBox(height: 6),
            Text(description, style: kMutedStyle.copyWith(fontSize: 12.5, height: 1.4)),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: pills),
          ],
        ),
      );
}
