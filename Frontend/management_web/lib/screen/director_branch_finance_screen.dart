import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_finance_screen.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorBranchFinanceScreen extends StatefulWidget {
  const DirectorBranchFinanceScreen({super.key});

  @override
  State<DirectorBranchFinanceScreen> createState() => _DirectorBranchFinanceScreenState();
}

class _DirectorBranchFinanceScreenState extends State<DirectorBranchFinanceScreen>
    with ApiScreen, BranchTabScreen {
  Map<String, dynamic> _finance = {};

  @override
  Future<VoidCallback> fetchTab(int id) async {
    final finance = await ApiService.instance.getBranchFinance(id);
    return () => _finance = finance;
  }

  @override
  Widget build(BuildContext context) => DirectorBranchPage(
        tab: 'Finance',
        branchId: branchId,
        branchName: branchName,
        child: content(() {
          final grades = asMaps(_finance['by_grade_level']);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DirectorCardRow(
                children: [
                  DirectorStatCard(
                    label: 'Fees collected',
                    value: moneyText(_finance['collected']),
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
                ],
              ),
              const SizedBox(height: 18),
              MonthlyFeesCard(months: asMaps(_finance['monthly_collected'])),
              const SizedBox(height: 18),
              DirectorCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DirectorHeading('Fees by grade level'),
                    const SizedBox(height: 16),
                    if (grades.isEmpty) const Text('No invoices for this branch yet.', style: kMutedStyle),
                    for (final g in grades)
                      DirectorBarRow(
                        label: textOr(g['grade_level'], 'Not set'),
                        progress: (asNum(g['collection_rate']) ?? 0) / 100,
                        value: percentText(g['collection_rate']),
                        color: isLowCollection(g['collection_rate'])
                            ? DirectorColors.redText
                            : DirectorColors.primaryBlue,
                      ),
                  ],
                ),
              ),
            ],
          );
        }),
      );
}
