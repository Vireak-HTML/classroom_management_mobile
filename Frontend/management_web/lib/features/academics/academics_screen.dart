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
import '../../widgets/stats.dart';
import '../../widgets/table.dart';
import '../reports/export_report.dart';
import 'academics_api.dart';
import 'grade_distribution_card.dart';

class AcademicsScreen extends StatefulWidget {
  const AcademicsScreen({super.key});

  @override
  State<AcademicsScreen> createState() => _AcademicsScreenState();
}

class _AcademicsScreenState extends State<AcademicsScreen> with ApiScreen {
  Map<String, dynamic> _academics = {};

  @override
  Future<VoidCallback> fetch() async {
    final academics = await ApiService.instance.getAcademics();
    return () => _academics = academics;
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiService.instance;
    return AppPage(
      title: 'Academics',
      subtitle: api.isDirector ? 'Performance across branches' : 'Performance in ${api.branchLabel}',
      actions: [
        if (api.can('export_reports'))
          AppButton.soft(
            'Export',
            icon: Icons.download_rounded,
            busy: busy,
            onPressed: () => submit(() => exportReportWithDialog(context, reportType: 'academics')),
          ),
        if (api.canOpen('/director/academics/classes/add'))
          AppButton(
            'Create class',
            icon: Icons.add_rounded,
            onPressed: () => context.openInSection('/director/academics/classes/add'),
          ),
      ],
      child: content(
        () => AppStack(
          children: [
            AppSplit(
              children: [
                _subjects(),
                GradeDistributionCard(distribution: asMaps(_academics['grade_distribution'])),
              ],
            ),
            AppSection(title: 'Subject average by branch', child: _branchTable()),
          ],
        ),
      ),
    );
  }

  Widget _subjects() {
    final subjects = asMaps(_academics['average_by_subject']);
    return AppSection(
      title: 'Average grade by subject',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (subjects.isEmpty) const Text('No graded work yet.', style: AppText.muted),
          for (final s in subjects)
            BarRow(
              label: textOr(s['subject']),
              progress: (asNum(s['average']) ?? 0) / 100,
              value: percentText(s['average']),
            ),
        ],
      ),
    );
  }

  Widget _branchTable() {
    final branches = asMaps(_academics['by_branch']);
    final averages = [
      for (final b in branches)
        {for (final s in asMaps(b['subjects'])) '${s['subject']}': asNum(s['average'])},
    ];
    final subjects = {for (final a in averages) ...a.keys}.toList()..sort();
    return AppTable(
      caption: 'Subject average by branch',
      columns: [
        const AppColumn('Subject', flex: 3),
        for (final b in branches) AppColumn(textOr(b['branch']), number: true),
      ],
      empty: 'No graded work yet.',
      rows: [for (final subject in subjects) _subjectRow(subject, [for (final a in averages) a[subject]])],
    );
  }

  /// The lowest branch in each subject is marked, with an arrow as well as in red.
  AppRow _subjectRow(String subject, List<num?> values) {
    final known = values.nonNulls.toList()..sort();
    final lowest = known.length > 1 && known.first < known.last ? known.first : null;
    return AppRow([
      subject,
      for (final v in values)
        v != null && v == lowest
            ? Text.rich(
                TextSpan(
                  children: [
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Icon(Icons.arrow_downward, size: 14, color: AppColors.danger),
                    ),
                    TextSpan(text: ' ${percentText(v)}'),
                  ],
                ),
                semanticsLabel: '${percentText(v)}, the lowest',
                style: AppText.strong.copyWith(color: AppColors.danger),
              )
            : percentText(v),
    ]);
  }
}
