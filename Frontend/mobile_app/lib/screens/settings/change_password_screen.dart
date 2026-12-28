import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../services/firebase_sign_in.dart';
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
    final ok = await send(
      () => Api.instance.post('/account/password', {
        'current_password': _current.text,
        'password': _new.text,
        'password_confirmation': _repeat.text,
      }),
    );
    if (!ok || !mounted) return;
    TextInput.finishAutofillContext();
    popWith(context, 'Password changed.');
  }

  /// Also the way to a first password for someone who only used Google.
  Future<void> _sendLink(String email) async {
    if (await run(() => Api.instance.post('/auth/forgot-password', {'email': email})) && mounted) {
      showMessage(context, 'We sent a link to $email. Choose a new password there.');
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: 'Change Password',
        action: 'Update password',
        onSubmit: _save,
        busy: busy,
        problem: problem,
        children: [
          AppField(
            controller: _current,
            label: 'Current password',
            check: need('Enter your current password.'),
            password: true,
            autofill: AutofillHints.password,
          ),
          NewPasswordFields(password: _new, repeat: _repeat, isNew: 'new '),
          if (ownEmail(Api.instance.user) case final email when email.isNotEmpty && FirebaseSignIn.instance.isOn)
            LinkButton('No password yet, or forgot it?', onPressed: busy ? null : () => _sendLink(email)),
        ],
      );
}
