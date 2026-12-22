import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> with Busy {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final problem = _current.text.isEmpty
        ? 'Enter your current password.'
        : _new.text.length < 8
            ? 'Use at least 8 characters for your new password.'
            : _new.text != _repeat.text
                ? "The two new passwords don't match."
                : null;
    if (problem != null) return showMessage(context, problem);
    final ok = await run(
      () => Api.instance.post('/account/password', {
        'current_password': _current.text,
        'password': _new.text,
        'password_confirmation': _repeat.text,
      }),
    );
    if (!ok || !mounted) return;
    TextInput.finishAutofillContext();
    popWith(context, 'Password changed. Your other devices are signed out.');
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Change Password',
        bottom: AppButton('Update password', busy: busy, onPressed: _save),
        children: [
          AppField(
            controller: _current,
            label: 'Current password',
            hint: 'Enter current password',
            password: true,
            autofill: AutofillHints.password,
          ),
          AppField(
            controller: _new,
            label: 'New password',
            hint: 'Enter new password',
            password: true,
            autofill: AutofillHints.newPassword,
          ),
          AppField(
            controller: _repeat,
            label: 'Confirm new password',
            hint: 'Re-enter new password',
            password: true,
            autofill: AutofillHints.newPassword,
            action: TextInputAction.done,
            onSubmitted: _save,
          ),
          const Note('Use at least 8 characters. A few unrelated words are easy to remember and hard to guess.'),
        ],
      );
}
