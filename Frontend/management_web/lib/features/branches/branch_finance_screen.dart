import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import '../../widgets/stats.dart';
import '../finance/monthly_fees_card.dart';
import 'branch_page.dart';
import 'branches_api.dart';

class BranchFinanceScreen extends StatefulWidget {
  final int branchId;

  const BranchFinanceScreen({super.key, required this.branchId});

  @override
  State<BranchFinanceScreen> createState() => _BranchFinanceScreenState();
}

class _BranchFinanceScreenState extends State<BranchFinanceScreen> with ApiScreen, BranchScreen {
  Map<String, dynamic> _finance = {};

  @override
  int get branchId => widget.branchId;

  @override
  Widget get skeleton => const AppLoading(stats: 3);

  @override
  Future<VoidCallback> fetchTab() async {
    final finance = await ApiService.instance.getBranchFinance(branchId);
    return () => _finance = finance;
  }

  @override
  Widget build(BuildContext context) => branchPage(
        tab: '/finance',
        child: () {
          final grades = asMaps(_finance['by_grade_level']);
          return AppStack(
            children: [
              AppGrid(
                children: [
                  StatCard(label: 'Fees collected', value: moneyText(_finance['collected']), note: 'all invoices'),
                  StatCard(label: 'Outstanding', value: moneyText(_finance['outstanding']), note: 'still to be paid'),
                  StatCard(
                    label: 'Collection rate',
                    value: percentText(_finance['collection_rate']),
                    note: 'collected out of billed',
                  ),
                ],
              ),
              MonthlyFeesCard(months: asMaps(_finance['monthly_collected'])),
              AppSection(
                title: 'Fees by grade level',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (grades.isEmpty) const Text('No invoices for this branch yet.', style: AppText.muted),
                    for (final g in grades)
                      BarRow(
                        label: textOr(g['grade_level'], 'Not set'),
                        progress: (asNum(g['collection_rate']) ?? 0) / 100,
                        value: percentText(g['collection_rate']),
                        color: isLowCollection(g['collection_rate']) ? AppColors.danger : AppColors.primary,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      );
}
