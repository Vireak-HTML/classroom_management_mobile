import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../branches/branches_api.dart';
import 'finance_api.dart';

const _categories = ['Salaries', 'Rent', 'Utilities', 'Supplies', 'Maintenance', 'Transport', 'Other'];

/// Enters an expense of one of the [branches]. Returns whether it was saved.
Future<bool> showExpenseDialog(BuildContext context, List<Map<String, dynamic>> branches) async =>
    await showAppDialog<bool>(context, (_) => _ExpenseDialog(branches)) ?? false;

class _ExpenseDialog extends StatefulWidget {
  final List<Map<String, dynamic>> branches;

  const _ExpenseDialog(this.branches);

  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> with FormSending {
  final _amount = TextEditingController();
  final _details = TextEditingController();
  late final _date = TextEditingController(text: isoDate(DateTime.now()));
  late int? _branchId = widget.branches.length == 1 ? asInt(widget.branches.first['id']) : null;
  String? _category;

  @override
  void dispose() {
    for (final c in [_amount, _details, _date]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await send(
      () => ApiService.instance.createExpense({
        'branch_id': _branchId,
        'category': _category,
        'description': optionalText(_details.text),
        'amount': parseAmount(_amount.text),
        'incurred_on': _date.text,
      }),
    );
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: 'Add expense',
        action: 'Save expense',
        busy: busy,
        error: error,
        onSubmit: _save,
        children: [
          if (widget.branches.length > 1)
            AppDropdown<int>(
              label: 'Branch',
              value: _branchId,
              required: true,
              items: branchOptions(widget.branches),
              onChanged: (v) => _branchId = v,
            ),
          AppDropdown<String>(
            label: 'Category',
            value: _category,
            required: true,
            items: [for (final c in _categories) (value: c, label: c)],
            onChanged: (v) => _category = v,
          ),
          AppSplit.fields(
            children: [
              AppAmountField(label: 'Amount', controller: _amount),
              AppDateField(label: 'Date', controller: _date, required: true, check: checkNotInFuture),
            ],
          ),
          AppTextField(label: 'Details', hint: 'e.g. Electricity for November', controller: _details),
        ],
      );
}
