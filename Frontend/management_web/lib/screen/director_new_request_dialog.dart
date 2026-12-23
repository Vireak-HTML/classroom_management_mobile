import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

const Map<String, String> kRequestTypes = {
  'hire': 'Hire request',
  'class': 'New class request',
  'leave': 'Leave request',
  'budget': 'Budget request',
  'schedule': 'Schedule change',
};

/// Returns the request to send, or null when cancelled.
Future<Map<String, dynamic>?> showNewRequestDialog(BuildContext context, {required List<Map<String, dynamic>> staff}) =>
    showDialog<Map<String, dynamic>>(context: context, builder: (_) => _NewRequestDialog(staff: staff));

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
  String? _problem;

  /// What the subject field asks for, and how the request's title starts.
  static const _subjects = {
    'hire': (label: 'Position or subject', hint: 'e.g. Physics teacher', title: 'New hire'),
    'class': (label: 'Class or subject', hint: 'e.g. Grade 9 Biology', title: 'New class'),
    'leave': (label: 'Kind of leave', hint: 'e.g. Medical', title: 'Leave'),
    'budget': (label: 'What is it for?', hint: 'e.g. Lab equipment', title: 'Budget'),
    'schedule': (label: 'Class to change', hint: 'e.g. Grade 8 Mathematics', title: 'Schedule change'),
  };

  @override
  void dispose() {
    for (final c in [_subject, _amount, _from, _until, _reason]) {
      c.dispose();
    }
    super.dispose();
  }

  void _send() {
    final subject = _subject.text.trim();
    final reason = _reason.text.trim();
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', ''));
    final leave = _type == 'leave';
    final problem = subject.isEmpty || reason.isEmpty
        ? 'Fill in "${_subjects[_type]!.label}" and the reason.'
        : leave && _staffId == null
            ? 'Choose who the leave is for.'
            : leave && _from.text.isEmpty
                ? 'Choose the first day of leave.'
                : leave && _until.text.isNotEmpty && _until.text.compareTo(_from.text) < 0
                    ? 'The last day is before the first day.'
                    : _type == 'budget' && (amount == null || amount <= 0)
                        ? 'Enter the amount as a number.'
                        : null;
    if (problem != null) {
      setState(() => _problem = problem);
      return;
    }
    final person = widget.staff.where((s) => asInt(s['id']) == _staffId).firstOrNull;
    Navigator.of(context).pop({
      'type': _type,
      'title': '${_subjects[_type]!.title}: ${leave ? textOr(person?['name']) : subject}',
      'position_or_subject': subject,
      'reason': reason,
      if (_from.text.isNotEmpty) 'needed_from': _from.text,
      if (leave && _until.text.isNotEmpty) 'needed_until': _until.text,
      if (leave) 'staff_id': _staffId,
      if (_type == 'budget') 'amount': amount,
    });
  }

  @override
  Widget build(BuildContext context) {
    final leave = _type == 'leave';
    final subject = _subjects[_type]!;
    const gap = SizedBox(height: 14);
    return DirectorDialog(
      title: 'New request',
      actions: [
        DirectorButton.soft('Cancel', onPressed: () => Navigator.of(context).pop()),
        DirectorButton('Send request', onPressed: _send),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DirectorDropdown<String>(
            label: 'Type',
            value: _type,
            items: [for (final t in kRequestTypes.entries) (value: t.key, label: t.value)],
            onChanged: (v) => setState(() {
              _type = v;
              _problem = null;
            }),
          ),
          gap,
          if (leave) ...[
            DirectorDropdown<int>(
              label: 'Who is it for?',
              value: _staffId,
              items: [for (final s in widget.staff) (value: asInt(s['id'])!, label: textOr(s['name']))],
              onChanged: (v) => setState(() => _staffId = v),
            ),
            gap,
          ],
          DirectorTextField(label: subject.label, hint: subject.hint, controller: _subject),
          gap,
          if (_type == 'budget') ...[
            DirectorTextField(label: 'Amount (USD)', hint: 'e.g. 1500', controller: _amount),
            gap,
          ],
          if (leave)
            DirectorCardRow(
              children: [
                DirectorDateField(label: 'First day', controller: _from),
                DirectorDateField(label: 'Last day', controller: _until),
              ],
            )
          else
            DirectorDateField(label: 'Needed from', controller: _from),
          gap,
          DirectorTextField(
            label: 'Reason',
            hint: 'What should the School Director know?',
            controller: _reason,
            multiline: true,
          ),
          if (_problem != null) ...[
            const SizedBox(height: 10),
            Text(_problem!, style: kMutedStyle.copyWith(color: DirectorColors.redText)),
          ],
        ],
      ),
    );
  }
}
