import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';

/// Returns the fields of a new term, or of [term] after editing, or null when cancelled.
Future<Map<String, dynamic>?> showTermDialog(BuildContext context, {Map<String, dynamic>? term}) =>
    showAppDialog<Map<String, dynamic>>(context, (_) => _TermDialog(term: term));

class _TermDialog extends StatefulWidget {
  final Map<String, dynamic>? term;

  const _TermDialog({this.term});

  @override
  State<_TermDialog> createState() => _TermDialogState();
}

class _TermDialogState extends State<_TermDialog> {
  late final _name = TextEditingController(text: textOr(widget.term?['name'], ''));
  late final _starts = TextEditingController(text: textOr(widget.term?['starts_at'], '').split('T').first);
  late final _ends = TextEditingController(text: textOr(widget.term?['ends_at'], '').split('T').first);
  late String _status = textOr(widget.term?['status'], 'upcoming');

  @override
  void dispose() {
    for (final c in [_name, _starts, _ends]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() => Navigator.of(context).pop({
        'name': _name.text.trim(),
        'starts_at': _starts.text,
        'ends_at': _ends.text,
        'status': _status,
      });

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: widget.term == null ? 'Add term' : 'Edit term',
        action: widget.term == null ? 'Add term' : 'Save term',
        onSubmit: _save,
        children: [
          AppTextField(label: 'Name', hint: 'e.g. Term 1', controller: _name, required: true),
          AppSplit.fields(
            children: [
              AppDateField(label: 'Starts', controller: _starts, required: true),
              AppDateField(
                label: 'Ends',
                controller: _ends,
                required: true,
                check: (ends) => ends.compareTo(_starts.text) <= 0 ? 'The term must end after it starts.' : null,
              ),
            ],
          ),
          AppDropdown<String>(
            label: 'Status',
            value: _status,
            items: [
              for (final s in const ['upcoming', 'active', 'completed']) (value: s, label: humanizeStatus(s)),
            ],
            onChanged: (v) => setState(() => _status = v),
          ),
        ],
      );
}
