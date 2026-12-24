import 'package:material_ui/material_ui.dart';

import '../../core/access.dart';
import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/chips.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../../widgets/table.dart';
import '../branches/branches_api.dart';
import 'staff_api.dart';

class StaffScreen extends StatefulWidget {
  /// Only shows the people of this branch.
  final int? branchId;

  const StaffScreen({super.key, this.branchId});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> with ApiScreen {
  List<Map<String, dynamic>> _staff = [];
  List<Map<String, dynamic>> _branches = [];

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final [staff, branches] = await Future.wait([api.getStaff(), api.getBranches()]);
    return () {
      _staff = staff;
      _branches = branches;
    };
  }

  String get _subtitle {
    if (!ready) return 'Teachers, managers and other staff';
    final count = plural(_staff.length, 'person', 'people');
    return ApiService.instance.isDirector
        ? '$count across ${plural(_branches.length, 'branch', 'branches')}'
        : '$count in ${ApiService.instance.branchLabel}';
  }

  List<Map<String, dynamic>> _of(int? branchId) =>
      [for (final s in _staff) if (branchId == null || asInt(s['branch_id']) == branchId) s];

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Staff',
        subtitle: _subtitle,
        actions: [
          if (ApiService.instance.canOpen('/director/staff/add'))
            AppButton(
              'Add staff',
              icon: Icons.add_rounded,
              onPressed: () => context.openInSection('/director/staff/add'),
            ),
        ],
        child: content(
          () => AppStack(
            children: [
              if (ApiService.instance.isDirector)
                AppChips<int?>(
                  options: [
                    (value: null, label: 'All branches (${_staff.length})'),
                    for (final b in branchOptions(_branches))
                      (value: b.value, label: '${b.label} (${_of(b.value).length})'),
                  ],
                  selected: widget.branchId,
                  onSelected: (id) => context.setFilter('branch', id?.toString()),
                ),
              AppSection(
                title: 'All staff',
                child: AppTable(
                  key: ValueKey(widget.branchId),
                  caption: 'Staff',
                  columns: const [
                    AppColumn('Name', flex: 4),
                    AppColumn('Role', flex: 3),
                    AppColumn('Branch', flex: 3),
                    AppColumn('Subject', flex: 3),
                    AppColumn('Classes', number: true),
                    AppColumn('Status', flex: 3),
                  ],
                  empty: 'No staff here yet.',
                  rows: [
                    for (final s in _of(widget.branchId))
                      AppRow(
                        onTap: () => context.openInSection('/director/staff/${s['id']}'),
                        [
                          PersonName(textOr(s['name'])),
                          humanizeRole(s['role'] as String?),
                          relationName(s['branch']),
                          textOr(s['subject']),
                          '${asInt(s['classes_count']) ?? 0}',
                          StaffStatusPill(s),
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
