import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/states.dart';
import '../../widgets/stats.dart';
import '../../widgets/table.dart';
import 'finance_api.dart';
import 'payment_dialog.dart';

/// One invoice with its payments.
class InvoiceScreen extends StatefulWidget {
  final int invoiceId;

  const InvoiceScreen({super.key, required this.invoiceId});

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> with ApiScreen {
  static const _invoicesPath = '/director/finance/invoices';

  Map<String, dynamic> _invoice = {};

  List<Map<String, dynamic>> get _payments => asMaps(_invoice['payments']);

  @override
  Widget get skeleton => const AppLoading(stats: 3);

  @override
  Future<VoidCallback> fetch() async {
    final invoice = await ApiService.instance.getInvoice(widget.invoiceId);
    return () => _invoice = invoice;
  }

  Future<void> _pay() async {
    if (!await showPaymentDialog(context, _invoice) || !mounted) return;
    showMessage(context, 'Payment saved.');
    await load(quiet: true);
  }

  Future<void> _delete() async {
    final confirmed = await confirmAction(
      context,
      title: 'Delete this invoice?',
      message: '${relationName(_invoice['student'])} no longer has to pay “${textOr(_invoice['title'])}”.',
      action: 'Delete invoice',
    );
    if (!confirmed) return;
    final deleted = await submit(() => ApiService.instance.deleteInvoice(widget.invoiceId), success: 'Invoice deleted.');
    if (deleted && mounted) context.leaveForm(_invoicesPath);
  }

  Future<void> _takeBack(Map<String, dynamic> payment) async {
    final confirmed = await confirmAction(
      context,
      title: 'Remove this payment?',
      message: 'Only do this when it was entered by mistake. ${exactMoneyText(payment['amount'])} is then still to be paid.',
      action: 'Remove payment',
    );
    if (!confirmed) return;
    await submit(
      () => ApiService.instance.deletePayment(asInt(payment['id'])!),
      success: 'Payment removed.',
      reload: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = _invoice.isNotEmpty && ApiService.instance.canEditFinance;
    final balance = balanceOf(_invoice);
    return AppPage(
      title: textOr(_invoice['title'], 'Invoice'),
      subtitle: _invoice.isEmpty ? null : '${relationName(_invoice['student'])} · ${relationName(_invoice['branch'])}',
      parents: const [(label: 'Invoices', path: _invoicesPath)],
      actions: [
        if (canEdit && _payments.isEmpty && balance == asNum(_invoice['amount']))
          AppButton.soft('Delete invoice', icon: Icons.delete_outline_rounded, busy: busy, onPressed: _delete),
        if (canEdit && balance > 0)
          AppButton('Record payment', icon: Icons.add_rounded, busy: busy, onPressed: _pay),
      ],
      child: content(
        () => AppStack(
          children: [
            AppGrid(
              children: [
                StatCard(
                  label: 'Amount',
                  value: exactMoneyText(_invoice['amount']),
                  note: 'due ${dateText(_invoice['due_date'])}',
                ),
                StatCard(label: 'Paid', value: exactMoneyText(_invoice['paid_amount'])),
                StatCard(
                  label: 'To be paid',
                  value: exactMoneyText(balance),
                  pill: StatusPill(invoiceStatusOf(_invoice)),
                ),
              ],
            ),
            _paymentsCard(),
          ],
        ),
      ),
    );
  }

  Widget _paymentsCard() {
    final director = ApiService.instance.isDirector;
    return AppSection(
      title: 'Payments',
      child: AppTable(
        caption: 'Payments',
        columns: [
          const AppColumn('Date', flex: 3),
          const AppColumn('Entered by', flex: 3),
          const AppColumn('Amount', number: true),
          if (director) const AppColumn('Correct'),
        ],
        empty: 'Nothing was paid yet.',
        rows: [
          for (final p in _payments)
            AppRow([
              formatShortDate(p['paid_at'] as String?),
              relationName(p['recorder']),
              exactMoneyText(p['amount']),
              if (director) AppButton.soft('Remove', dense: true, busy: busy, onPressed: () => _takeBack(p)),
            ]),
        ],
      ),
    );
  }
}
