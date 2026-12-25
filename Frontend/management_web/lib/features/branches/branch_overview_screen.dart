import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/layout.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../../widgets/states.dart';
import '../../widgets/stats.dart';
import 'branch_page.dart';

class BranchOverviewScreen extends StatefulWidget {
  final int branchId;

  const BranchOverviewScreen({super.key, required this.branchId});

  @override
  State<BranchOverviewScreen> createState() => _BranchOverviewScreenState();
}

class _BranchOverviewScreenState extends State<BranchOverviewScreen> with ApiScreen, BranchScreen {
  @override
  int get branchId => widget.branchId;

  @override
  Widget get skeleton => const AppLoading(stats: 4);

  @override
  Widget build(BuildContext context) => branchPage(
        tab: '',
        child: () => AppStack(
          children: [
            AppGrid(
              children: [
                StatCard(
                  label: 'Students',
                  value: '${asInt(branch['students_count']) ?? 0}',
                  pill: AppPill('${asInt(branch['student_capacity']) ?? 0} places'),
                ),
                StatCard(
                  label: 'Teachers',
                  value: '${asInt(branch['teachers_count']) ?? 0}',
                  note: 'teaching staff',
                ),
                StatCard(label: 'Classes', value: '${asInt(branch['classes_count']) ?? 0}', note: 'in this branch'),
                StatCard(
                  label: 'Attendance target',
                  value: percentText(branch['attendance_target'] ?? 95),
                  note: 'of students present',
                ),
              ],
            ),
            AppSection(
              title: 'Branch details',
              child: AppGrid(
                minWidth: 240,
                children: [
                  AppInfo('City', textOr(branch['city'])),
                  AppInfo('Address', textOr(branch['address'])),
                  AppInfo('Opening date', dateText(branch['opening_date'])),
                  AppInfo('Manager email', textOr(branch['manager_email'])),
                  AppInfo(
                    'Permission preset',
                    branch['permission_preset'] == 'branch_manager_default'
                        ? 'Branch Manager (default)'
                        : textOr(branch['permission_preset']),
                  ),
                  AppInfo('Grade levels', textOr(asTexts(branch['grade_levels']).join(', '))),
                ],
              ),
            ),
          ],
        ),
      );
}
