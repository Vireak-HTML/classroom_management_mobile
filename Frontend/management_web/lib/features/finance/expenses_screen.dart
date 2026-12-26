import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/page.dart';
import '../../widgets/table.dart';
import '../branches/branches_api.dart';
import 'expense_dialog.dart';
import 'finance_api.dart';
import 'finance_tabs.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> with ApiScreen {
  List<Map<String, dynamic>> _expenses = [];
  List<Map<String, dynamic>> _branches = [];

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final [expenses, branches] = await Future.wait([api.getExpenses(), api.getBranches()]);
    return () {
      _expenses = expenses;
      _branches = branches;
    };
  }

  Future<void> _add() async {
    if (!await showExpenseDialog(context, _branches) || !mounted) return;
    showMessage(context, 'Expense saved.');
    await load(quiet: true);
  }

  Future<void> _delete(Map<String, dynamic> expense) async {
    final confirmed = await confirmAction(
      context,
      title: 'Delete this expense?',
      message: '${textOr(expense['category'])}, ${exactMoneyText(expense['amount'])}, ${dateText(expense['incurred_on'])}. '
          'It no longer counts in the totals.',
      action: 'Delete expense',
    );
    if (!confirmed) return;
    await submit(
      () => ApiService.instance.deleteExpense(asInt(expense['id'])!),
      success: 'Expense deleted.',
      reload: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiService.instance;
    final total = _expenses.fold<num>(0, (sum, e) => sum + (asNum(e['amount']) ?? 0));
    return AppPage(
      title: 'Expenses',
      subtitle: 'What the school spends · ${api.branchLabel}',
      tabs: const FinanceTabs('/director/finance/expenses'),
      actions: [
        if (ready && api.canEditFinance && _branches.isNotEmpty)
          AppButton('Add expense', icon: Icons.add_rounded, onPressed: _add),
      ],
      child: content(
        () => AppSection(
          title: plural(_expenses.length, 'expense'),
          note: _expenses.isEmpty ? null : '${exactMoneyText(total)} in total',
          child: AppTable(
            caption: 'Expenses',
            columns: [
              const AppColumn('Category', flex: 3),
              const AppColumn('Details', flex: 4),
              if (api.isDirector) const AppColumn('Branch', flex: 3),
              const AppColumn('Date'),
              const AppColumn('Amount', number: true),
              if (api.canEditFinance) const AppColumn('Correct'),
            ],
            empty: 'No expenses yet.',
            rows: [
              for (final e in _expenses)
                AppRow([
                  textOr(e['category']),
                  textOr(e['description']),
                  if (api.isDirector) relationName(e['branch']),
                  dateText(e['incurred_on']),
                  exactMoneyText(e['amount']),
                  if (api.canEditFinance)
                    AppButton.soft('Delete', dense: true, busy: busy, onPressed: () => _delete(e)),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}
