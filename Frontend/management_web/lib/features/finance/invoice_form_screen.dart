import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/search_picker.dart';
import '../branches/branches_api.dart';
import '../students/students_api.dart';
import 'finance_api.dart';

/// Adds an invoice for one student.
class InvoiceFormScreen extends StatefulWidget {
  const InvoiceFormScreen({super.key});

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> with ApiScreen {
  static const _back = '/director/finance/invoices';

  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _due = TextEditingController();
  int? _branchId;
  int? _studentId;
  List<Map<String, dynamic>> _branches = [];
  List<Map<String, dynamic>> _students = [];

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final [branches, students] = await Future.wait([api.getBranches(), api.getStudents()]);
    return () {
      _branches = branches;
      _students = students;
      if (branches.length == 1) _branchId = asInt(branches.first['id']);
    };
  }

  @override
  void dispose() {
    for (final c in [_title, _amount, _due]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await submit(
      () => ApiService.instance.createInvoice({
        'branch_id': _branchId,
        'student_id': _studentId,
        'title': _title.text.trim(),
        'amount': parseAmount(_amount.text),
        'due_date': _due.text,
      }),
      success: 'Invoice added.',
    );
    if (saved && mounted) context.leaveForm(_back);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Add invoice',
        parents: const [(label: 'Invoices', path: _back)],
        maxWidth: AppLayout.form,
        child: content(
          () => AppCard(
            child: AppForm(
              action: 'Add invoice',
              busy: busy,
              onSubmit: _save,
              onCancel: () => context.leaveForm(_back),
              children: [
                if (_branches.length > 1)
                  AppDropdown<int>(
                    label: 'Branch',
                    value: _branchId,
                    required: true,
                    items: branchOptions(_branches),
                    onChanged: (v) => setState(() {
                      _branchId = v;
                      _studentId = null;
                    }),
                  ),
                AppSearchPicker<int>(
                  // Another branch has other students, so what was typed goes too.
                  key: ValueKey(_branchId),
                  label: 'Student',
                  hint: _branchId == null ? 'Choose the branch first' : 'Type a name or student number',
                  enabled: _branchId != null,
                  required: true,
                  items: [
                    for (final s in _students)
                      if (asInt(s['branch_id']) == _branchId)
                        (
                          value: asInt(s['id'])!,
                          label: textOr(s['name']),
                          note: [s['grade_level'], s['student_code']].nonNulls.join(' · '),
                        ),
                  ],
                  onChanged: (id) => _studentId = id,
                ),
                AppTextField(label: 'What it is for', hint: 'e.g. Term 1 fees', controller: _title, required: true),
                AppSplit.fields(
                  children: [
                    AppAmountField(label: 'Amount', controller: _amount),
                    AppDateField(label: 'Due date', controller: _due, required: true),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
