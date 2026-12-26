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
import '../../widgets/table.dart';
import '../reports/export_report.dart';
import 'finance_api.dart';
import 'finance_tabs.dart';
import 'monthly_fees_card.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> with ApiScreen {
  Map<String, dynamic> _finance = {};

  @override
  Widget get skeleton => const AppLoading(stats: 4);

  @override
  Future<VoidCallback> fetch() async {
    final finance = await ApiService.instance.getFinanceSummary();
    return () => _finance = finance;
  }

  void _openBranch(Map<String, dynamic> b) => context.go('/director/branches/${b['branch_id']}/finance');

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Finance',
        subtitle: 'Fees and expenses · ${ApiService.instance.branchLabel}',
        tabs: const FinanceTabs('/director/finance'),
        actions: [
          if (ApiService.instance.can('export_reports'))
            AppButton(
              'Export finance report',
              icon: Icons.download_rounded,
              busy: busy,
              onPressed: () => submit(() => exportReportWithDialog(context, reportType: 'finance')),
            ),
        ],
        child: content(
          () => AppStack(
            children: [
              AppGrid(
                children: [
                  StatCard(label: 'Fees collected', value: moneyText(_finance['fees_collected']), note: 'all invoices'),
                  StatCard(label: 'Outstanding', value: moneyText(_finance['outstanding']), note: 'still to be paid'),
                  StatCard(
                    label: 'Collection rate',
                    value: percentText(_finance['collection_rate']),
                    note: 'collected out of billed',
                  ),
                  StatCard(label: 'Expenses', value: moneyText(_finance['expenses']), note: 'recorded so far'),
                ],
              ),
              AppSplit(
                flex: const [2, 1],
                minWidth: 280,
                children: [MonthlyFeesCard(months: asMaps(_finance['monthly_collected'])), _followUp()],
              ),
              _branches(),
            ],
          ),
        ),
      );

  Widget _followUp() {
    final overdue = [
      for (final b in asMaps(_finance['by_branch']))
        if ((asNum(b['overdue']) ?? 0) > 0) b,
    ]..sort((a, b) => asNum(b['overdue'])!.compareTo(asNum(a['overdue'])!));
    return AppSection(
      title: 'Needs follow-up',
      child: AppList(
        empty: 'No overdue fees.',
        children: [
          for (final b in overdue.take(4))
            AppListRow(
              title: textOr(b['branch']),
              subtitle: '${moneyText(b['overdue'])} overdue',
              trailing: (asNum(b['collection_rate']) ?? 0) < 85
                  ? const AppPill('High', tone: Tone.danger)
                  : const AppPill('Medium', tone: Tone.warning),
              onTap: () => _openBranch(b),
            ),
        ],
      ),
    );
  }

  Widget _branches() => AppSection(
        title: 'By branch',
        child: AppTable(
          caption: 'Fees by branch',
          columns: const [
            AppColumn('Branch', flex: 3),
            AppColumn('Collected', number: true),
            AppColumn('Outstanding', number: true),
            AppColumn('Collection rate', flex: 3),
          ],
          empty: 'No branches yet.',
          rows: [
            for (final b in asMaps(_finance['by_branch']))
              AppRow(
                onTap: () => _openBranch(b),
                [
                  textOr(b['branch']),
                  moneyText(b['collected']),
                  moneyText(b['outstanding']),
                  PercentBar(b['collection_rate'], low: isLowCollection(b['collection_rate'])),
                ],
              ),
          ],
        ),
      );
}
