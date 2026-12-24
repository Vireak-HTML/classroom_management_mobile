import 'package:material_ui/material_ui.dart';

import '../../core/access.dart';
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
import '../../widgets/states.dart';
import '../../widgets/stats.dart';
import 'branches_api.dart';

class BranchesScreen extends StatefulWidget {
  const BranchesScreen({super.key});

  @override
  State<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends State<BranchesScreen> with ApiScreen {
  List<Map<String, dynamic>> _branches = [];

  @override
  Future<VoidCallback> fetch() async {
    final branches = await ApiService.instance.getBranches();
    return () => _branches = branches;
  }

  @override
  Widget build(BuildContext context) {
    final add = ApiService.instance.canOpen('/director/branches/add')
        ? AppButton(
            'Add branch',
            icon: Icons.add_rounded,
            onPressed: () => context.openInSection('/director/branches/add'),
          )
        : null;
    return AppPage(
      title: 'Branches',
      subtitle: ready ? plural(_branches.length, 'branch', 'branches') : 'The places where your school teaches',
      actions: [?add],
      child: content(
        () => _branches.isEmpty
            ? AppEmpty(
                icon: Icons.apartment_rounded,
                title: 'No branches yet.',
                message: add == null ? null : 'Add the first one to invite its manager and enroll students.',
              )
            : AppGrid(minWidth: 380, children: [for (final b in _branches) _card(b)]),
      ),
    );
  }

  Widget _card(Map<String, dynamic> b) {
    final students = asInt(b['students_count']) ?? 0;
    final capacity = asInt(b['student_capacity']) ?? 0;
    return AppCard(
      onTap: () => context.openInSection('/director/branches/${b['id']}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 18,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppHeading(textOr(b['name'])),
                    Text(
                      [b['city'], b['address']].nonNulls.join(' · '),
                      overflow: TextOverflow.ellipsis,
                      style: AppText.muted,
                    ),
                  ],
                ),
              ),
              StatusPill(b['status'] as String?),
            ],
          ),
          Wrap(
            spacing: 28,
            runSpacing: 8,
            children: [
              _number('Students', '$students / $capacity'),
              _number('Teachers', '${asInt(b['teachers_count']) ?? 0}'),
              _number('Attendance target', percentText(b['attendance_target'] ?? 95)),
            ],
          ),
          ProgressBar(
            capacity > 0 ? students / capacity : 0,
            color: b['status'] == 'needs_attention' ? AppColors.danger : AppColors.primary,
          ),
        ],
      ),
    );
  }

  static Widget _number(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(label, style: AppText.muted), Text(value, style: AppText.strong)],
      );
}
