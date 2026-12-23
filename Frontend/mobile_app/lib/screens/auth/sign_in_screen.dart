import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../widgets/loads.dart';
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
    final name = _name.text.trim();
    if (name.isEmpty || _password.text.isEmpty) {
      return showMessage(context, 'Enter your ${widget.teacher ? 'email' : 'email or student number'} and password.');
    }
    // The router opens the right tabs as soon as this succeeds.
    if (await run(() => Api.instance.signIn(name, _password.text))) TextInput.finishAutofillContext();
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.teacher ? 'teacher' : 'student';
    final notice = Api.instance.notice;
    return AuthPage(
      role: role,
      title: 'Welcome back',
      message: 'Sign in to keep your ${widget.teacher ? 'classroom moving' : 'learning on track'}.',
      bottom: [
        AppButton('Sign in', busy: busy, onPressed: _signIn),
        const SizedBox(height: 8),
        if (widget.teacher)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Note('No account yet? Ask your school to invite you.', center: true),
          )
        else
          AuthLink(text: 'New to ClassMaster?', link: 'Sign up', onPressed: () => context.go('/auth/student/sign-up')),
      ],
      children: [
        if (notice != null) ...[
          AppCard(
            color: context.colors.warningContainer,
            child: Text(notice, style: TextStyle(fontSize: 14, color: context.colors.warning)),
          ),
          const SizedBox(height: 20),
        ],
        AppField(
          controller: _name,
          label: widget.teacher ? 'Email address' : 'Email or student number',
          hint: 'you@school.edu',
          keyboard: TextInputType.emailAddress,
          autofill: AutofillHints.username,
        ),
        const SizedBox(height: 18),
        AppField(
          controller: _password,
          label: 'Password',
          hint: 'Enter your password',
          password: true,
          autofill: AutofillHints.password,
          action: TextInputAction.done,
          onSubmitted: _signIn,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: LinkButton('Forgot password?', onPressed: () => context.go('/auth/$role/forgot-password')),
        ),
      ],
    );
  }
}
