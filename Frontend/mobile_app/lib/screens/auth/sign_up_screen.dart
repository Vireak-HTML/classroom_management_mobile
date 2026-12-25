import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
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
    if (await send(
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
        onSubmit: _signUp,
        bottom: [
          AuthLink(
            text: 'By creating an account you agree to the',
            link: 'Terms and Privacy Policy',
            onPressed: () => push(context, const TermsPrivacyScreen()),
          ),
          FormActions(action: 'Create account', busy: busy, problem: problem),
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
            check: need('Enter your full name.'),
            capitals: TextCapitalization.words,
            autofill: AutofillHints.name,
          ),
          AppField.email(
            controller: _email,
            check: need('Enter your email address.', and: checkEmail),
            autofill: AutofillHints.username,
          ),
          NewPasswordFields(password: _password, repeat: _repeat),
        ],
      );
}
