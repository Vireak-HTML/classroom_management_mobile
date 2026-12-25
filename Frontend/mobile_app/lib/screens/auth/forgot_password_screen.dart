import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../widgets/ui.dart';
import 'auth_page.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({required this.teacher, super.key});

  final bool teacher;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> with Busy {
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final sent = await send(() => Api.instance.post('/auth/forgot-password', {'email': _email.text.trim()}));
    if (sent && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.teacher ? 'Teacher' : 'Student';
    if (_sent) {
      return AuthPage(
        role: role,
        title: 'Check your email',
        message: 'If ${_email.text.trim()} has an account, a link to choose a new password is on its way. '
            'It opens in your browser. Then come back here to sign in.',
        bottom: [
          AppButton('Back to sign in', onPressed: () => context.go('/auth/${role.toLowerCase()}/sign-in')),
          LinkButton('Use another email', onPressed: () => setState(() => _sent = false)),
        ],
        children: const [],
      );
    }
    return AuthPage(
      role: role,
      title: 'Forgot your password?',
      message: "Enter your email address and we'll send you a link to choose a new one.",
      onSubmit: _send,
      bottom: [FormActions(action: 'Send link', busy: busy, problem: problem)],
      children: [
        AppField.email(controller: _email, check: need('Enter your email address.', and: checkEmail), last: true),
        if (!widget.teacher) const Note('No email on your account? Ask your school office to help you.'),
      ],
    );
  }
}
