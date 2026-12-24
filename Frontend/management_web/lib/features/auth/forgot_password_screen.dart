import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/tap.dart';
import 'auth_api.dart';
import 'auth_page.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> with FormSending {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (await send(() => ApiService.instance.forgotPassword(email)) && mounted) {
      context.go('/check-email', extra: email);
    }
  }

  @override
  Widget build(BuildContext context) => AuthPage(
        title: 'Reset your password',
        message: 'Enter your email and we will send you a reset link.',
        children: [
          AppForm.narrow(
            action: 'Send reset link',
            busy: busy,
            error: error,
            onSubmit: _send,
            children: [
              AppTextField.email(
                label: 'Email address',
                hint: 'director@school.edu',
                controller: _email,
                required: true,
                autofocus: true,
                autofillHints: const [AutofillHints.username],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(child: AppLink('Back to sign in', onPressed: () => context.go('/signin'))),
        ],
      );
}
