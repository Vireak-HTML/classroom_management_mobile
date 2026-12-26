import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import 'finance_api.dart';

/// Enters money that was received for [invoice]. Returns whether it was saved.
Future<bool> showPaymentDialog(BuildContext context, Map<String, dynamic> invoice) async =>
    await showAppDialog<bool>(context, (_) => _PaymentDialog(invoice)) ?? false;

class _PaymentDialog extends StatefulWidget {
  final Map<String, dynamic> invoice;

  const _PaymentDialog(this.invoice);

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> with FormSending {
  late final _balance = balanceOf(widget.invoice);
  late final _amount = TextEditingController(text: exactMoneyText(_balance).substring(1));
  late final _date = TextEditingController(text: isoDate(DateTime.now()));

  @override
  void dispose() {
    _amount.dispose();
    _date.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await send(
      () => ApiService.instance.recordPayment(
        asInt(widget.invoice['id'])!,
        amount: parseAmount(_amount.text)!,
        paidOn: _date.text,
      ),
    );
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: 'Record payment',
        action: 'Save payment',
        busy: busy,
        error: error,
        onSubmit: _save,
        children: [
          AppSplit.fields(
            children: [
              AppAmountField(
                label: 'Amount received',
                controller: _amount,
                autofocus: true,
                check: (amount) => amount > _balance ? 'Only ${exactMoneyText(_balance)} is still to be paid.' : null,
              ),
              AppDateField(label: 'Received on', controller: _date, required: true, check: checkNotInFuture),
            ],
          ),
        ],
      );
}
