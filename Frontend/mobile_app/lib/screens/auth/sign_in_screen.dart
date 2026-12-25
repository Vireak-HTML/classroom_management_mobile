import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../widgets/ui.dart';
import 'auth_page.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({required this.teacher, super.key});

  /// Only changes the words. The account decides which side of the app opens.
  final bool teacher;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> with Busy {
  final _name = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    // The router opens the right tabs as soon as this succeeds.
    if (await send(() => Api.instance.signIn(_name.text.trim(), _password.text))) TextInput.finishAutofillContext();
  }

  @override
  Widget build(BuildContext context) {
    final teacher = widget.teacher;
    return AuthPage(
      role: teacher ? 'Teacher' : 'Student',
      title: 'Welcome back',
      message: 'Sign in to keep your ${teacher ? 'classroom moving' : 'learning on track'}.',
      onSubmit: _signIn,
      bottom: [
        // Why the last session ended, until there is something newer to say.
        FormActions(action: 'Sign in', busy: busy, problem: problem, notice: Api.instance.notice),
        if (teacher)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.s),
            child: Note('No account yet? Your school makes one for you.', center: true),
          )
        else
          AuthLink(text: 'New to ClassMaster?', link: 'Sign up', onPressed: () => context.go('/auth/student/sign-up')),
      ],
      children: [
        AppField(
          controller: _name,
          label: teacher ? 'Email address' : 'Email or student number',
          hint: 'you@school.edu',
          check: need('Enter your ${teacher ? 'email address' : 'email or student number'}.'),
          keyboard: TextInputType.emailAddress,
          autofill: AutofillHints.username,
        ),
        AppField(
          controller: _password,
          label: 'Password',
          check: need('Enter your password.'),
          password: true,
          autofill: AutofillHints.password,
          last: true,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: LinkButton(
            'Forgot password?',
            onPressed: () => context.go('/auth/${teacher ? 'teacher' : 'student'}/forgot-password'),
          ),
        ),
      ],
    );
  }
}
