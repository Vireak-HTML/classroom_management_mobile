import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../../widgets/table.dart';
import 'branch_page.dart';
import 'branches_api.dart';

class BranchTeachersScreen extends StatefulWidget {
  final int branchId;

  const BranchTeachersScreen({super.key, required this.branchId});

  @override
  State<BranchTeachersScreen> createState() => _BranchTeachersScreenState();
}

class _BranchTeachersScreenState extends State<BranchTeachersScreen> with ApiScreen, BranchScreen {
  List<Map<String, dynamic>> _teachers = [];

  @override
  int get branchId => widget.branchId;

  @override
  Future<VoidCallback> fetchTab() async {
    final teachers = await ApiService.instance.getBranchTeachers(branchId);
    return () => _teachers = teachers;
  }

  @override
  Widget build(BuildContext context) => branchPage(
        tab: '/teachers',
        child: () => AppSection(
          title: 'Teachers in $branchName',
          child: AppTable(
            caption: 'Teachers',
            columns: const [
              AppColumn('Teacher', flex: 4),
              AppColumn('Subject', flex: 3),
              AppColumn('Classes', number: true),
              AppColumn('Attendance', number: true),
              AppColumn('Status'),
            ],
            empty: 'No teachers in this branch yet.',
            rows: [
              for (final t in _teachers)
                AppRow(
                  onTap: () => context.go('/director/staff/${t['id']}'),
                  [
                    PersonName(textOr(t['name'])),
                    textOr(t['subject']),
                    '${asInt(t['classes_count']) ?? 0}',
                    percentText(t['attendance_rate']),
                    StatusPill(asBool(t['on_leave']) ? 'on_leave' : 'active'),
                  ],
                ),
            ],
          ),
        ),
      );
}
