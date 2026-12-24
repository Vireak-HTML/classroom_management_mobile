import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/card.dart';
import '../../widgets/stats.dart';

/// How many percent of graded work got each grade of the school's grading scale, best grade first.
class GradeDistributionCard extends StatelessWidget {
  final List<Map<String, dynamic>> distribution;

  const GradeDistributionCard({super.key, required this.distribution});

  /// For the best grades; every grade after these is red.
  static const _colors = [AppColors.success, AppColors.primary, AppColors.warning];

  @override
  Widget build(BuildContext context) => AppSection(
        title: 'Grade distribution',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (distribution.isEmpty) const Text('No grading scale saved.', style: AppText.muted),
            for (final (i, g) in distribution.indexed)
              BarRow(
                label: '${g['grade']} (${g['min']} to ${g['max']})',
                progress: (asNum(g['percent']) ?? 0) / 100,
                value: percentText(g['percent']),
                color: i < _colors.length ? _colors[i] : AppColors.danger,
              ),
          ],
        ),
      );
}
