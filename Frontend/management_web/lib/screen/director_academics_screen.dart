import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_add_class_screen.dart';
import 'director_shell.dart';
import 'director_widgets.dart';
import 'web_export_report_dialog.dart';

class DirectorAcademicsScreen extends StatefulWidget {
  const DirectorAcademicsScreen({super.key});

  @override
  State<DirectorAcademicsScreen> createState() => _DirectorAcademicsScreenState();
}

class _DirectorAcademicsScreenState extends State<DirectorAcademicsScreen> with ApiScreen {
  Map<String, dynamic> _academics = {};

  @override
  Future<VoidCallback> fetch() async {
    final academics = await ApiService.instance.getAcademics();
    return () => _academics = academics;
  }

  Future<void> _createClass() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DirectorAddClassScreen()));
    if (mounted) load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Academics',
      title: 'Academics',
      subtitle: ApiService.instance.isDirector
          ? 'Performance across branches'
          : 'Performance in ${ApiService.instance.branchLabel}',
      headerAction: Row(
        children: [
          if (ApiService.instance.can('create_classes_schedules')) DirectorButton('Create class', onPressed: _createClass),
          if (ApiService.instance.can('export_reports')) ...[
            const SizedBox(width: 10),
            DirectorButton.soft(
              busy ? 'Exporting...' : 'Export',
              onPressed: busy ? null : () => submit(() => exportReportWithDialog(context, reportType: 'academics')),
            ),
          ],
        ],
      ),
      child: content(() {
        final subjects = asMaps(_academics['average_by_subject']);
        final branches = asMaps(_academics['by_branch']);
        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DirectorCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DirectorHeading('Average grade by subject'),
                        const SizedBox(height: 16),
                        if (subjects.isEmpty) const Text('No graded work yet.', style: kMutedStyle),
                        for (final s in subjects)
                          DirectorBarRow(
                            label: textOr(s['subject']),
                            progress: (asNum(s['average']) ?? 0) / 100,
                            value: percentText(s['average']),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(child: GradeDistributionCard(distribution: asMap(_academics['grade_distribution']))),
              ],
            ),
            const SizedBox(height: 18),
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DirectorHeading('Subject average by branch'),
                  const SizedBox(height: 16),
                  _branchTable(branches),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _branchTable(List<Map<String, dynamic>> branches) {
    final averages = [
      for (final b in branches)
        {for (final s in asMaps(b['subjects'])) '${s['subject']}': asNum(s['average'])},
    ];
    final subjects = {for (final a in averages) ...a.keys}.toList()..sort();
    return DirectorTable(
      columns: [
        (label: 'Subject', flex: 3),
        for (final b in branches) (label: textOr(b['branch']), flex: 2),
      ],
      emptyMessage: 'No graded work yet.',
      rows: [for (final subject in subjects) _subjectRow(subject, [for (final a in averages) a[subject]])],
    );
  }

  /// The lowest branch in each subject is shown in red.
  DirectorTableRow _subjectRow(String subject, List<num?> values) {
    final known = values.nonNulls.toList()..sort();
    final lowest = known.length > 1 && known.first < known.last ? known.first : null;
    return DirectorTableRow([
      Text(subject, style: kCellBoldStyle),
      for (final v in values)
        Text(
          percentText(v),
          style: v != null && v == lowest ? kCellBoldStyle.copyWith(color: DirectorColors.redText) : kCellStyle,
        ),
    ]);
  }
}

/// How many percent of graded work got each letter.
class GradeDistributionCard extends StatelessWidget {
  final Map<String, dynamic> distribution;

  const GradeDistributionCard({super.key, required this.distribution});

  static const _grades = [
    (letter: 'A', label: 'A (90 to 100)', color: DirectorColors.greenText),
    (letter: 'B', label: 'B (80 to 89)', color: DirectorColors.primaryBlue),
    (letter: 'C', label: 'C (70 to 79)', color: Color(0xFFB45309)),
    (letter: 'D', label: 'D (60 to 69)', color: DirectorColors.redText),
    (letter: 'F', label: 'F (below 60)', color: DirectorColors.redText),
  ];

  @override
  Widget build(BuildContext context) => DirectorCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DirectorHeading('Grade distribution'),
            const SizedBox(height: 16),
            for (final g in _grades)
              DirectorBarRow(
                label: g.label,
                progress: (asNum(distribution[g.letter]) ?? 0) / 100,
                value: percentText(distribution[g.letter]),
                color: g.color,
              ),
          ],
        ),
      );
}
