import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/card.dart';

/// Fee collection under 90% is shown in red.
bool isLowCollection(dynamic rate) => (asNum(rate) ?? 100) < 90;

/// Bar chart of the fees collected in each of the last months.
class MonthlyFeesCard extends StatelessWidget {
  final List<Map<String, dynamic>> months;

  const MonthlyFeesCard({super.key, required this.months});

  /// "2026-11" becomes "Nov".
  static String _monthName(dynamic month) {
    final number = int.tryParse('$month'.split('-').last) ?? 0;
    return number >= 1 && number <= 12 ? monthNames[number - 1] : '$month';
  }

  static String _short(num amount) => amount >= 1000
      ? '\$${(amount / 1000).toStringAsFixed(amount % 1000 == 0 ? 0 : 1)}k'
      : '\$${amount.round()}';

  @override
  Widget build(BuildContext context) {
    final amounts = [for (final m in months) asNum(m['collected']) ?? 0];
    final highest = amounts.fold<num>(0, (a, b) => a > b ? a : b);
    return AppSection(
      title: 'Fees collected, last ${plural(months.length, 'month')}',
      child: highest == 0
          ? const SizedBox(
              height: 140,
              child: Center(child: Text('No payments recorded in this period.', style: AppText.muted)),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 8,
              children: [
                for (final (i, month) in months.indexed)
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        spacing: 6,
                        children: [
                          FittedBox(child: Text(_short(amounts[i]), style: AppText.label)),
                          Container(
                            constraints: const BoxConstraints(maxWidth: 44),
                            height: amounts[i] / highest * 140,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          Text(_monthName(month['month']), style: AppText.muted),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
