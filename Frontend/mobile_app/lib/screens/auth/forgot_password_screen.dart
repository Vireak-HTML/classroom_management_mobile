import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../widgets/loads.dart';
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
    final email = _email.text.trim();
    if (!email.contains('@')) return showMessage(context, 'Enter your email address.');
    if (await run(() => Api.instance.post('/auth/forgot-password', {'email': email})) && mounted) {
      setState(() => _sent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.teacher ? 'teacher' : 'student';
    return AuthPage(
      role: role,
      title: _sent ? 'Check your email' : 'Forgot your password?',
      message: _sent
          ? 'If ${_email.text.trim()} has an account, a link to choose a new password is on its way. '
              'It opens in your browser. Then come back here to sign in.'
          : "Enter your email address and we'll send you a link to choose a new one.",
      bottom: [
        AppButton(
          _sent ? 'Back to sign in' : 'Send link',
          busy: busy,
          onPressed: _sent ? () => context.go('/auth/$role/sign-in') : _send,
        ),
        if (_sent) ...[
          const SizedBox(height: 8),
          LinkButton('Use another email', onPressed: () => setState(() => _sent = false)),
        ],
      ],
      children: [
        if (!_sent) ...[
          AppField(
            controller: _email,
            label: 'Email address',
            hint: 'you@school.edu',
            keyboard: TextInputType.emailAddress,
            autofill: AutofillHints.email,
            action: TextInputAction.done,
            onSubmitted: _send,
          ),
          if (!widget.teacher) ...[
            const SizedBox(height: 12),
            const Note('No email on your account? Ask your school office to help you.'),
          ],
        ],
      ],
    );
  }
}
