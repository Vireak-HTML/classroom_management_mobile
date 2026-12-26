import 'package:material_ui/material_ui.dart';

import '../../widgets/tabs.dart';

/// The links between the finance pages.
class FinanceTabs extends StatelessWidget {
  final String current;

  const FinanceTabs(this.current, {super.key});

  @override
  Widget build(BuildContext context) => AppTabs(
        current: current,
        tabs: const [
          (label: 'Overview', path: '/director/finance'),
          (label: 'Invoices', path: '/director/finance/invoices'),
          (label: 'Expenses', path: '/director/finance/expenses'),
        ],
      );
}
