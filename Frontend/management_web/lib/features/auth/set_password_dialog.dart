import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import 'first_password_field.dart';
import 'google_sign_in.dart';
import 'no_password_link.dart';

typedef SavePassword = Future<void> Function({required String password, required String ownPassword});

/// Gives [name] a new password, for example when they forgot theirs. Returns whether it was saved.
Future<bool> showSetPasswordDialog(BuildContext context, {required String name, required SavePassword save}) async =>
    await showAppDialog<bool>(context, (_) => _SetPasswordDialog(name: name, save: save)) ?? false;

class _SetPasswordDialog extends StatefulWidget {
  final String name;
  final SavePassword save;

  const _SetPasswordDialog({required this.name, required this.save});

  @override
  State<_SetPasswordDialog> createState() => _SetPasswordDialogState();
}

class _SetPasswordDialogState extends State<_SetPasswordDialog> with FormSending {
  final _new = TextEditingController();
  final _own = TextEditingController();

  @override
  void dispose() {
    _new.dispose();
    _own.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await send(() => widget.save(password: _new.text, ownPassword: _own.text));
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: 'Set a new password',
        action: 'Save password',
        busy: busy,
        error: error,
        onSubmit: _save,
        children: [
          Text(
            'This signs ${widget.name} out, and the old password stops working. Make sure it is really them who asked.',
            style: AppText.body,
          ),
          FirstPasswordField(_new, label: 'New password'),
          AppTextField(
            label: 'Your own password',
            hint: 'To check that it is you',
            controller: _own,
            required: true,
            password: true,
            autofillHints: const [AutofillHints.password],
          ),
          if (GoogleSignIn.instance.isOn) const NoPasswordLink(),
        ],
      );
}
