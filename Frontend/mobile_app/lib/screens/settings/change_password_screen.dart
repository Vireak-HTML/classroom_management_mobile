import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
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
        ],
      );
}
