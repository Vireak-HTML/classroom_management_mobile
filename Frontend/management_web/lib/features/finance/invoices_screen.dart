import 'package:material_ui/material_ui.dart';

import '../../core/access.dart';
import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/chips.dart';
import '../../widgets/fields.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../../widgets/table.dart';
import 'finance_api.dart';
import 'finance_tabs.dart';

class InvoicesScreen extends StatefulWidget {
  /// "overdue", "paid" or "all". Without one, the invoices that are still to be paid.
  final String? show;

  const InvoicesScreen({super.key, this.show});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> with ApiScreen {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _invoices = [];

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Future<VoidCallback> fetch() async {
    final invoices = await ApiService.instance.getInvoices();
    return () => _invoices = invoices;
  }

  static bool _belongs(Map<String, dynamic> invoice, String? show) => switch (show) {
        'all' => true,
        'paid' || 'overdue' => invoiceStatusOf(invoice) == show,
        _ => invoiceStatusOf(invoice) != 'paid',
      };

  bool _matches(Map<String, dynamic> invoice) {
    final text = '${relationName(invoice['student'])} ${invoice['title']} ${relationName(invoice['branch'])}'.toLowerCase();
    return _search.text.toLowerCase().split(' ').every(text.contains);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Invoices',
        subtitle: 'Fees for students · ${ApiService.instance.branchLabel}',
        tabs: const FinanceTabs('/director/finance/invoices'),
        actions: [
          if (ApiService.instance.canOpen('/director/finance/invoices/add'))
            AppButton(
              'Add invoice',
              icon: Icons.add_rounded,
              onPressed: () => context.openInSection('/director/finance/invoices/add'),
            ),
        ],
        child: content(
          () => AppStack(
            children: [
              AppChips<String?>(
                options: [
                  for (final (value, label) in const [
                    (null, 'To be paid'),
                    ('overdue', 'Overdue'),
                    ('paid', 'Paid'),
                    ('all', 'All'),
                  ])
                    (value: value, label: '$label (${_invoices.where((i) => _belongs(i, value)).length})'),
                ],
                selected: widget.show,
                onSelected: (show) => context.setFilter('show', show),
              ),
              _list(),
            ],
          ),
        ),
      );

  Widget _list() {
    final director = ApiService.instance.isDirector;
    final shown = [for (final i in _invoices) if (_belongs(i, widget.show) && _matches(i)) i];
    final open = shown.fold<num>(0, (sum, i) => sum + balanceOf(i));
    return AppSection(
      title: plural(shown.length, 'invoice'),
      note: open > 0 ? '${exactMoneyText(open)} still to be paid' : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          AppTextField(label: 'Search', hint: 'Student, invoice or branch', controller: _search),
          AppTable(
            key: ValueKey((widget.show, _search.text)),
            caption: 'Invoices',
            columns: [
              const AppColumn('Student', flex: 4),
              const AppColumn('Invoice', flex: 3),
              if (director) const AppColumn('Branch', flex: 3),
              const AppColumn('Due'),
              const AppColumn('Amount', number: true),
              const AppColumn('To be paid', number: true),
              const AppColumn('Status'),
            ],
            empty: _invoices.isEmpty ? 'No invoices yet.' : 'No invoices match.',
            rows: [
              for (final i in shown)
                AppRow(
                  onTap: () => context.openInSection('/director/finance/invoices/${i['id']}'),
                  [
                    PersonName(relationName(i['student'])),
                    textOr(i['title']),
                    if (director) relationName(i['branch']),
                    dateText(i['due_date']),
                    exactMoneyText(i['amount']),
                    exactMoneyText(balanceOf(i)),
                    StatusPill(invoiceStatusOf(i)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
