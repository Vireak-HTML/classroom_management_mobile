import 'package:material_ui/material_ui.dart';

import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';

/// Returns the reason to send with the rejection, or null when cancelled.
Future<String?> showRejectDialog(BuildContext context, {required String recipient}) =>
    showAppDialog<String>(context, (_) => _RejectDialog(recipient: recipient));

class _RejectDialog extends StatefulWidget {
  final String recipient;

  const _RejectDialog({required this.recipient});

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  static const _reasons = ['Not needed right now', 'Exceeds budget', 'Insufficient details'];

  final _message = TextEditingController();
  String _reason = _reasons.first;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  void _reject() {
    final message = _message.text.trim();
    Navigator.of(context).pop(message.isEmpty ? _reason : '$_reason: $message');
  }

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: 'Reject this request?',
        action: 'Reject',
        danger: true,
        onSubmit: _reject,
        children: [
          AppDropdown<String>(
            label: 'Reason',
            value: _reason,
            items: [for (final r in _reasons) (value: r, label: r)],
            onChanged: (r) => setState(() => _reason = r),
          ),
          AppTextField(
            label: 'Message to ${widget.recipient}',
            hint: 'Add a short explanation',
            controller: _message,
            multiline: true,
          ),
        ],
      );
}
