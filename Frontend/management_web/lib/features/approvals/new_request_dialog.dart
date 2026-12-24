import 'package:material_ui/material_ui.dart';

import '../../core/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';

/// What a manager can ask for: the name of the type, what its subject field asks for, and how
/// the title of the request starts.
const kRequestTypes = {
  'hire': (label: 'Hire request', subject: 'Position or subject', hint: 'e.g. Physics teacher', title: 'New hire'),
  'class': (label: 'New class request', subject: 'Class or subject', hint: 'e.g. Grade 9 Biology', title: 'New class'),
  'leave': (label: 'Leave request', subject: 'Kind of leave', hint: 'e.g. Medical', title: 'Leave'),
  'budget': (label: 'Budget request', subject: 'What is it for?', hint: 'e.g. Lab equipment', title: 'Budget'),
  'schedule': (label: 'Schedule change', subject: 'Class to change', hint: 'e.g. Grade 8 Mathematics', title: 'Schedule change'),
};

/// Returns the request to send, or null when cancelled.
Future<Map<String, dynamic>?> showNewRequestDialog(BuildContext context, {required List<Map<String, dynamic>> staff}) =>
    showAppDialog<Map<String, dynamic>>(context, (_) => _NewRequestDialog(staff: staff));

class _NewRequestDialog extends StatefulWidget {
  final List<Map<String, dynamic>> staff;

  const _NewRequestDialog({required this.staff});

  @override
  State<_NewRequestDialog> createState() => _NewRequestDialogState();
}

class _NewRequestDialogState extends State<_NewRequestDialog> {
  final _subject = TextEditingController();
  final _amount = TextEditingController();
  final _from = TextEditingController();
  final _until = TextEditingController();
  final _reason = TextEditingController();
  String _type = 'hire';
  int? _staffId;

  @override
  void dispose() {
    for (final c in [_subject, _amount, _from, _until, _reason]) {
      c.dispose();
    }
    super.dispose();
  }

  static double? _amountOf(String text) => double.tryParse(text.replaceAll(',', ''));

  void _send() {
    final leave = _type == 'leave';
    final person = widget.staff.where((s) => asInt(s['id']) == _staffId).firstOrNull;
    final subject = _subject.text.trim();
    Navigator.of(context).pop({
      'type': _type,
      'title': '${kRequestTypes[_type]!.title}: ${leave ? textOr(person?['name']) : subject}',
      'position_or_subject': subject,
      'reason': _reason.text.trim(),
      'needed_from': ?optionalText(_from.text),
      if (leave) 'needed_until': ?optionalText(_until.text),
      if (leave) 'staff_id': _staffId,
      if (_type == 'budget') 'amount': _amountOf(_amount.text.trim()),
    });
  }

  @override
  Widget build(BuildContext context) {
    final type = kRequestTypes[_type]!;
    final leave = _type == 'leave';
    return AppForm.dialog(
      title: 'New request',
      action: 'Send request',
      onSubmit: _send,
      children: [
        AppDropdown<String>(
          label: 'Type',
          value: _type,
          items: [for (final t in kRequestTypes.entries) (value: t.key, label: t.value.label)],
          onChanged: (v) => setState(() => _type = v),
        ),
        if (leave)
          AppDropdown<int>(
            label: 'Who is it for?',
            value: _staffId,
            required: true,
            items: [for (final s in widget.staff) (value: asInt(s['id'])!, label: textOr(s['name']))],
            onChanged: (v) => setState(() => _staffId = v),
          ),
        AppTextField(label: type.subject, hint: type.hint, controller: _subject, required: true),
        if (_type == 'budget')
          AppTextField(
            label: 'Amount (USD)',
            hint: 'e.g. 1500',
            controller: _amount,
            required: true,
            keyboardType: TextInputType.number,
            check: (text) => (_amountOf(text) ?? 0) > 0 ? null : 'Enter the amount as a number.',
          ),
        if (leave)
          AppSplit.fields(
            children: [
              AppDateField(label: 'First day', controller: _from, required: true),
              AppDateField(
                label: 'Last day',
                controller: _until,
                check: (text) => text.isNotEmpty && text.compareTo(_from.text) < 0
                    ? 'The last day is before the first day.'
                    : null,
              ),
            ],
          )
        else
          AppDateField(label: 'Needed from', controller: _from),
        AppTextField(
          label: 'Reason',
          hint: 'What should the School Director know?',
          controller: _reason,
          multiline: true,
          required: true,
        ),
      ],
    );
  }
}
