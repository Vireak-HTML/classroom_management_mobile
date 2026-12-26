import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/fields.dart';

/// A password that the school chooses for someone else.
class FirstPasswordField extends StatelessWidget {
  final TextEditingController controller;
  final String label;

  const FirstPasswordField(this.controller, {super.key, this.label = 'Password'});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          AppTextField(
            label: label,
            hint: 'At least 8 characters',
            controller: controller,
            required: true,
            password: true,
            // Keeps the browser from filling in the password of the person who is signed in.
            autofillHints: const [AutofillHints.newPassword],
            check: checkNewPassword,
          ),
          const Text(
            'Give it to them yourself: no email is sent. They can change it later in their settings.',
            style: AppText.muted,
          ),
        ],
      );
}
