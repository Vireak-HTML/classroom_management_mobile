import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/access.dart';
import '../../core/api/api_service.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/tap.dart';
import 'auth_page.dart';
import 'google_button.dart';
import 'google_sign_in.dart';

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
  void initState() {
    super.initState();
    if (GoogleSignIn.instance.isOn) GoogleSignIn.instance.prepare();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final accepted = await send(() async {
      try {
        _challenge = await ApiService.instance.login(email: _email.text.trim(), password: _password.text);
      } on ApiException catch (e) {
        if (e.statusCode != 401 || !GoogleSignIn.instance.isOn) rethrow;
        // The first Google sign-in can remove an old password.
        throw ApiException(401, '${e.message} If you have used Google before, continue with Google or choose a new password.');
      }
    });
    if (!accepted || !mounted) return;
    TextInput.finishAutofillContext(); // lets the browser offer to save the password
    if (_challenge == null) _open();
  }

  Future<void> _continueWithGoogle() async {
    final google = GoogleSignIn.instance;
    final accepted = await send(() async {
      final proof = await google.ask();
      if (proof == null) return; // they closed Google's window
      try {
        _challenge = await ApiService.instance.loginWithProof(proof);
      } on Object catch (e) {
        await google.forget(unknown: e is ApiException && e.statusCode == 404);
        rethrow;
      }
      await google.forget();
    });
    if (accepted && mounted && ApiService.instance.isAuthenticated) _open();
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
        if (GoogleSignIn.instance.isOn) ...[
          const SizedBox(height: 12),
          GoogleButton(onPressed: busy ? null : _continueWithGoogle),
        ],
        const SizedBox(height: 8),
        Center(child: AppLink('Forgot password?', onPressed: () => context.go('/forgot-password'))),
      ],
    );
  }
}
