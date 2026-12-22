import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';
import 'web_export_report_dialog.dart';

/// Fee collection under 90% is shown in red.
bool isLowCollection(dynamic rate) => (asNum(rate) ?? 100) < 90;

class DirectorFinanceScreen extends StatefulWidget {
  const DirectorFinanceScreen({super.key});

  @override
  State<DirectorFinanceScreen> createState() => _DirectorFinanceScreenState();
}

class _DirectorFinanceScreenState extends State<DirectorFinanceScreen> with ApiScreen {
  Map<String, dynamic> _finance = {};

  @override
  Future<VoidCallback> fetch() async {
    final finance = await ApiService.instance.getFinanceSummary();
    return () => _finance = finance;
  }

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Finance',
      title: 'Finance',
      subtitle: 'Fees and expenses · ${ApiService.instance.branchLabel}',
      headerAction: ApiService.instance.can('export_reports')
          ? DirectorButton(
              busy ? 'Exporting...' : 'Export finance report',
              onPressed: busy ? null : () => submit(() => exportReportWithDialog(context, reportType: 'finance')),
            )
          : null,
      child: content(() {
        final branches = asMaps(_finance['by_branch']);
        final overdue = branches.where((b) => (asNum(b['overdue']) ?? 0) > 0).toList()
          ..sort((a, b) => asNum(b['overdue'])!.compareTo(asNum(a['overdue'])!));
        return Column(
          children: [
            DirectorCardRow(
              children: [
                DirectorStatCard(
                  label: 'Fees collected',
                  value: moneyText(_finance['fees_collected']),
                  note: 'all invoices',
                ),
                DirectorStatCard(
                  label: 'Outstanding',
                  value: moneyText(_finance['outstanding']),
                  note: 'still to be paid',
                ),
                DirectorStatCard(
                  label: 'Collection rate',
                  value: percentText(_finance['collection_rate']),
                  note: 'collected out of billed',
                ),
                DirectorStatCard(label: 'Expenses', value: moneyText(_finance['expenses']), note: 'recorded so far'),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: MonthlyFeesCard(months: asMaps(_finance['monthly_collected']))),
                const SizedBox(width: 16),
                Expanded(
                  child: DirectorCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DirectorHeading('Needs follow-up'),
                        const SizedBox(height: 16),
                        if (overdue.isEmpty) const Text('No overdue fees.', style: kMutedStyle),
                        for (final b in overdue.take(4)) _followUp(b),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DirectorHeading('By branch'),
                  const SizedBox(height: 16),
                  DirectorTable(
                    columns: const [
                      (label: 'Branch', flex: 3),
                      (label: 'Collected', flex: 2),
                      (label: 'Outstanding', flex: 2),
                      (label: 'Collection rate', flex: 3),
                    ],
                    emptyMessage: 'No branches yet.',
                    rows: [
                      for (final b in branches)
                        DirectorTableRow(
                          onTap: () => _openBranch(b),
                          [
                            Text(textOr(b['branch']), style: kCellBoldStyle),
                            Text(moneyText(b['collected']), style: kCellStyle),
                            Text(moneyText(b['outstanding']), style: kCellStyle),
                            DirectorPercentCell(b['collection_rate'], low: isLowCollection(b['collection_rate'])),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  void _openBranch(Map<String, dynamic> b) {
    Navigator.of(context).pushNamed('/director/branches/finance', arguments: b['branch_id']);
  }

  Widget _followUp(Map<String, dynamic> b) {
    final high = (asNum(b['collection_rate']) ?? 0) < 85;
    return InkWell(
      onTap: () => _openBranch(b),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(textOr(b['branch']), style: kCellBoldStyle.copyWith(fontSize: 13.5)),
                  Text('${moneyText(b['overdue'])} overdue', style: kMutedStyle),
                ],
              ),
            ),
            DirectorPill(
              text: high ? 'High' : 'Medium',
              bgColor: high ? DirectorColors.redBg : DirectorColors.amberBg,
              textColor: high ? DirectorColors.redText : DirectorColors.amberText,
            ),
          ],
        ),
      ),
    );
  }
}

/// Bar chart of the fees collected in each of the last months.
class MonthlyFeesCard extends StatelessWidget {
  final List<Map<String, dynamic>> months;

  const MonthlyFeesCard({super.key, required this.months});

  static const _names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// "2026-11" becomes "Nov".
  static String _monthName(String month) {
    final number = int.tryParse(month.split('-').last) ?? 0;
    return number >= 1 && number <= 12 ? _names[number - 1] : month;
  }

  static String _short(num amount) => amount >= 1000
      ? '\$${(amount / 1000).toStringAsFixed(amount % 1000 == 0 ? 0 : 1)}k'
      : '\$${amount.round()}';

  @override
  Widget build(BuildContext context) {
    final amounts = [for (final m in months) asNum(m['collected']) ?? 0];
    final highest = amounts.fold<num>(0, (a, b) => a > b ? a : b);
    return DirectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DirectorHeading('Fees collected, last ${plural(months.length, 'month')}'),
          const SizedBox(height: 24),
          if (highest == 0)
            const SizedBox(
              height: 140,
              width: double.infinity,
              child: Center(child: Text('No payments recorded in this period.', style: kMutedStyle)),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (var i = 0; i < months.length; i++)
                  Column(
                    children: [
                      Text(_short(amounts[i]), style: kCellBoldStyle.copyWith(fontSize: 11)),
                      const SizedBox(height: 6),
                      Container(
                        width: 44,
                        height: amounts[i] / highest * 140,
                        decoration: BoxDecoration(
                          color: DirectorColors.primaryBlue,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(_monthName('${months[i]['month']}'), style: kMutedStyle.copyWith(fontSize: 11)),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
