import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../auth/google_sign_in.dart';
import '../auth/no_password_link.dart';
import '../auth/reset_password_screen.dart';
import 'settings_api.dart';

/// Returns whether the password was changed.
Future<bool> showChangePasswordDialog(BuildContext context) async =>
    await showAppDialog<bool>(context, (_) => const _ChangePasswordDialog()) ?? false;

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> with FormSending {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_current, _new, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _change() async {
    final changed = await send(
      () => ApiService.instance.changePassword(
        currentPassword: _current.text,
        newPassword: _new.text,
        confirmPassword: _confirm.text,
      ),
    );
    if (changed && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: 'Change password',
        action: 'Update password',
        busy: busy,
        error: error,
        onSubmit: _change,
        children: [
          AppTextField(
            label: 'Current password',
            hint: 'Enter your current password',
            controller: _current,
            required: true,
            password: true,
            autofocus: true,
            autofillHints: const [AutofillHints.password],
          ),
          ...newPasswordFields(_new, _confirm),
          if (GoogleSignIn.instance.isOn) const NoPasswordLink(),
        ],
      );
}
