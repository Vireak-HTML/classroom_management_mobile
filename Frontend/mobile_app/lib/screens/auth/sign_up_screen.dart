import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import '../settings/terms_privacy_screen.dart';
import 'auth_page.dart';

/// Students create their own account, then join a class with its code.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> with Busy {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _repeat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _signUp() async {
    final problem = _name.text.trim().isEmpty
        ? 'Enter your full name.'
        : !_email.text.contains('@')
            ? 'Enter your email address.'
            : _password.text.length < 8
                ? 'Use at least 8 characters for your password.'
                : _password.text != _repeat.text
                    ? "The two passwords don't match."
                    : null;
    if (problem != null) return showMessage(context, problem);
    if (await run(
      () => Api.instance.signUp(name: _name.text.trim(), email: _email.text.trim(), password: _password.text),
    )) {
      TextInput.finishAutofillContext();
    }
  }

  @override
  Widget build(BuildContext context) => AuthPage(
        role: 'Student',
        title: 'Create your account',
        message: 'Keep classes and coursework in one place.',
        bottom: [
          AuthLink(
            text: 'By creating an account you agree to the',
            link: 'Terms and Privacy Policy',
            onPressed: () => push(context, const TermsPrivacyScreen()),
          ),
          const SizedBox(height: 4),
          AppButton('Create account', busy: busy, onPressed: _signUp),
          const SizedBox(height: 8),
          AuthLink(
            text: 'Already have an account?',
            link: 'Sign in',
            onPressed: () => context.go('/auth/student/sign-in'),
          ),
        ],
        children: [
          AppField(
            controller: _name,
            label: 'Full name',
            hint: 'e.g. Morgan Fisher',
            capitals: TextCapitalization.words,
            autofill: AutofillHints.name,
          ),
          const SizedBox(height: 16),
          AppField(
            controller: _email,
            label: 'Email address',
            hint: 'you@school.edu',
            keyboard: TextInputType.emailAddress,
            autofill: AutofillHints.username,
          ),
          const SizedBox(height: 16),
          AppField(
            controller: _password,
            label: 'Password',
            hint: 'Create a password',
            password: true,
            autofill: AutofillHints.newPassword,
          ),
          const SizedBox(height: 6),
          const Note('Use at least 8 characters.'),
          const SizedBox(height: 16),
          AppField(
            controller: _repeat,
            label: 'Confirm password',
            hint: 'Re-enter your password',
            password: true,
            autofill: AutofillHints.newPassword,
            action: TextInputAction.done,
            onSubmitted: _signUp,
          ),
        ],
      );
}
