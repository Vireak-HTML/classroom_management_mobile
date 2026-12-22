import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorStaffScreen extends StatefulWidget {
  const DirectorStaffScreen({super.key});

  @override
  State<DirectorStaffScreen> createState() => _DirectorStaffScreenState();
}

class _DirectorStaffScreenState extends State<DirectorStaffScreen> with ApiScreen {
  List<Map<String, dynamic>> _staff = [];
  List<Map<String, dynamic>> _branches = [];
  int? _branchId;

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final [staff, branches] = await Future.wait([api.getStaff(), api.getBranches()]);
    return () {
      _staff = staff;
      _branches = branches;
    };
  }

  Future<void> _open(String route, {Object? arguments}) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    if (mounted) load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final isDirector = ApiService.instance.isDirector;
    final shown = _staff.where((s) => _branchId == null || asInt(s['branch_id']) == _branchId).toList();
    int countFor(int? id) => _staff.where((s) => asInt(s['branch_id']) == id).length;

    return DirectorShell(
      activeNav: 'Staff',
      title: 'Staff',
      subtitle: loading || error != null
          ? 'Teachers, managers and other staff'
          : isDirector
              ? '${plural(_staff.length, 'person', 'people')} across ${plural(_branches.length, 'branch', 'branches')}'
              : '${plural(_staff.length, 'person', 'people')} in ${ApiService.instance.branchLabel}',
      headerAction: ApiService.instance.can('hire_new_teachers')
          ? DirectorButton('Add staff', onPressed: () => _open('/director/staff/add'))
          : null,
      child: content(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isDirector) ...[
              DirectorChips<int?>(
                options: [
                  (value: null, label: 'All branches ${_staff.length}'),
                  for (final b in _branches)
                    (value: asInt(b['id']), label: '${b['name']} ${countFor(asInt(b['id']))}'),
                ],
                selected: _branchId,
                onSelected: (id) => setState(() => _branchId = id),
              ),
              const SizedBox(height: 18),
            ],
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DirectorHeading('All staff'),
                  const SizedBox(height: 16),
                  DirectorTable(
                    columns: const [
                      (label: 'Name', flex: 3),
                      (label: 'Role', flex: 2),
                      (label: 'Branch', flex: 3),
                      (label: 'Subject', flex: 2),
                      (label: 'Classes', flex: 1),
                      (label: 'Status', flex: 2),
                    ],
                    emptyMessage: 'No staff here yet.',
                    rows: [
                      for (final s in shown)
                        DirectorTableRow(
                          onTap: () => _open('/director/staff/profile', arguments: s['id']),
                          [
                            DirectorPerson(textOr(s['name'])),
                            Text(humanizeRole(s['role'] as String?), style: kCellStyle),
                            Text(relationName(s['branch']), style: kCellStyle),
                            Text(textOr(s['subject']), style: kCellStyle),
                            Text('${asInt(s['classes_count']) ?? 0}', style: kCellStyle),
                            accountPill(s, status: asBool(s['on_leave']) ? 'on_leave' : 'active'),
                          ],
                        ),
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
}
