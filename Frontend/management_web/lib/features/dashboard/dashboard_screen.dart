import 'package:go_router/go_router.dart';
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
import '../../widgets/rows.dart';
import '../../widgets/states.dart';
import '../../widgets/stats.dart';
import '../../widgets/tap.dart';
import 'dashboard_api.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with ApiScreen {
  Map<String, dynamic> _data = {};

  @override
  Widget get skeleton => const AppLoading(stats: 4);

  @override
  Future<VoidCallback> fetch() async {
    final data = await ApiService.instance.getDashboard();
    return () => _data = data;
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiService.instance;
    final wholeSchool = api.can('view_school_dashboard', view: true);
    return AppPage(
      title: wholeSchool ? 'School overview' : 'Branch overview',
      subtitle: wholeSchool ? 'All branches' : api.branchLabel,
      actions: [
        AppButton.soft('Refresh', icon: Icons.refresh_rounded, onPressed: loading ? null : () => load(quiet: ready)),
      ],
      child: content(
        () => AppStack(
          children: [
            _numbers(),
            AppSplit(flex: const [3, 2], minWidth: 300, children: [_branches(), _approvals()]),
          ],
        ),
      ),
    );
  }

  Widget _numbers() {
    final kpis = asMap(_data['kpis']);
    final branches = asMaps(_data['branches']).length;
    final target = asNum(kpis['attendance_target']) ?? 95;
    final today = asNum(kpis['attendance_today']);
    return AppGrid(
      children: [
        StatCard(
          label: 'Students',
          value: '${asInt(kpis['students']) ?? 0}',
          pill: AppPill(plural(branches, 'branch', 'branches')),
        ),
        StatCard(label: 'Teachers', value: '${asInt(kpis['teachers']) ?? 0}', note: 'teaching staff'),
        StatCard(
          label: 'Attendance today',
          value: percentText(today),
          note: today == null ? 'not marked yet' : null,
          pill: today == null
              ? null
              : AppPill('Target ${percentText(target)}', tone: today >= target ? Tone.success : Tone.warning),
        ),
        StatCard(label: 'Average grade', value: percentText(kpis['average_grade']), note: 'all graded work'),
      ],
    );
  }

  Widget _branches() => AppSection(
        title: 'Branches',
        trailing: AppLink('View all', onPressed: () => context.go('/director/branches')),
        child: AppList(
          empty: 'No branches found.',
          children: [
            for (final b in asMaps(_data['branches']))
              AppListRow(
                title: textOr(b['name']),
                subtitle: '${textOr(b['city'])} · ${asInt(b['students_count']) ?? 0} of '
                    '${asInt(b['student_capacity']) ?? 0} places taken',
                trailing: StatusPill(b['status'] as String?),
                below: ProgressBar(
                  (asInt(b['students_count']) ?? 0) / (asInt(b['student_capacity']) ?? 1).clamp(1, 1 << 30),
                  color: b['status'] == 'needs_attention' ? AppColors.danger : AppColors.primary,
                ),
                onTap: () => context.go('/director/branches/${b['id']}'),
              ),
          ],
        ),
      );

  Widget _approvals() => AppSection(
        title: 'Pending approvals',
        trailing: AppLink('Review all', onPressed: () => context.go('/director/approvals')),
        child: AppList(
          empty: 'No pending requests.',
          children: [
            for (final a in asMaps(_data['pending_approvals']))
              AppListRow(
                title: textOr(a['title']),
                subtitle: '${relationName(a['branch'])} · ${relationName(a['requester'])}'
                    ' · ${formatRelativeTime(a['created_at'] as String?)}',
                trailing: StatusPill(a['status'] as String?),
                onTap: () => context.go('/director/approvals'),
              ),
          ],
        ),
      );
}
