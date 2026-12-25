import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/access.dart';
import '../../core/api/api_service.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/tap.dart';
import 'auth_page.dart';

class SignInScreen extends StatefulWidget {
  /// Why the person is here, such as a session that ended.
  final String? notice;

  /// The page to open afterwards, when someone followed a link to it.
  final String? next;

  const SignInScreen({super.key, this.notice, this.next});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> with FormSending {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  /// Set while the server waits for the code of the second step.
  String? _challenge;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final accepted = await send(() async {
      _challenge = await ApiService.instance.login(email: _email.text.trim(), password: _password.text);
    });
    if (!accepted || !mounted) return;
    TextInput.finishAutofillContext(); // lets the browser offer to save the password
    if (_challenge == null) _open();
  }

  Future<void> _verify() async {
    final accepted = await send(() async {
      try {
        await ApiService.instance.loginWithCode(challenge: _challenge!, code: _code.text.trim());
      } on ApiException catch (e) {
        _code.clear();
        if (e.statusCode == 401) _challenge = null; // took too long
        rethrow;
      }
    });
    if (accepted && mounted) _open();
  }

  /// Only pages of the portal itself, never an address from elsewhere.
  void _open() {
    final next = widget.next;
    final page = next != null && next.startsWith('/director/') ? next : ApiService.instance.homeRoute;
    Router.neglect(context, () => context.go(page));
  }

  void _back() => setState(() {
        _challenge = null;
        error = null;
        _code.clear();
      });

  @override
  Widget build(BuildContext context) {
    if (_challenge != null) {
      return AuthPage(
        key: const ValueKey('code'),
        title: 'Enter your code',
        message: 'Open your authenticator app and enter the code for ClassMaster. Without your phone, use a backup code.',
        children: [
          AppForm.narrow(
            action: 'Continue',
            busy: busy,
            error: error,
            onSubmit: _verify,
            children: [
              AppTextField(
                label: 'Code',
                hint: '123 456',
                controller: _code,
                required: true,
                autofocus: true,
                autofillHints: const [AutofillHints.oneTimeCode],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(child: AppLink('Back', onPressed: busy ? null : _back)),
        ],
      );
    }

    return AuthPage(
      key: const ValueKey('password'),
      title: 'Welcome back',
      message: widget.notice ?? ApiService.instance.endedReason ?? 'Sign in to manage your school.',
      children: [
        AppForm.narrow(
          action: 'Sign in',
          busy: busy,
          error: error,
          onSubmit: _signIn,
          children: [
            AppTextField.email(
              label: 'Email address',
              hint: 'director@school.edu',
              controller: _email,
              required: true,
              autofocus: true,
              autofillHints: const [AutofillHints.username],
            ),
            AppTextField(
              label: 'Password',
              hint: 'Enter your password',
              controller: _password,
              required: true,
              password: true,
              autofillHints: const [AutofillHints.password],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Center(child: AppLink('Forgot password?', onPressed: () => context.go('/forgot-password'))),
      ],
    );
  }
}
