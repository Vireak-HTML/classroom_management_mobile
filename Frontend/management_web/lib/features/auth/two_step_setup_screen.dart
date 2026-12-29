import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/access.dart';
import '../../core/api/api_service.dart';
import '../../widgets/button.dart';
import '../../widgets/copy_box.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/tap.dart';
import 'auth_api.dart';
import 'auth_page.dart';
import 'google_sign_in.dart';
import 'no_password_link.dart';

/// Turns on two-step verification: password, then the authenticator app, then the backup codes.
/// Managers land here after signing in when their school requires it.
class TwoStepSetupScreen extends StatefulWidget {
  const TwoStepSetupScreen({super.key});

  @override
  State<TwoStepSetupScreen> createState() => _TwoStepSetupScreenState();
}

class _TwoStepSetupScreenState extends State<TwoStepSetupScreen> with FormSending {
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _required = ApiService.instance.mustSetUpTwoStep;
  String? _key;
  List<String>? _backupCodes;

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _start() => send(() async => _key = await ApiService.instance.startTwoStep(_password.text));

  Future<void> _confirm() =>
      send(() async => _backupCodes = await ApiService.instance.confirmTwoStep(_code.text.trim()));

  /// Back to where this was opened: the security settings, or signing in.
  void _finish() => context.go(_required ? ApiService.instance.homeRoute : '/director/settings/security');

  Future<void> _leave() async {
    if (!_required) return _finish();
    try {
      await ApiService.instance.logout();
    } catch (_) {
      // Already signed out here; the unused session ends by itself.
    }
    if (mounted) context.go('/signin');
  }

  @override
  Widget build(BuildContext context) {
    if (_backupCodes case final codes?) {
      return AuthPage(
        key: const ValueKey('codes'),
        title: 'Save your backup codes',
        message: 'Without your phone, one of these codes signs you in. Each works once, and they are only '
            'shown now. Print them or keep them in a password manager.',
        children: [
          CopyBox(codes.join('\n')),
          const SizedBox(height: 16),
          AppButton('I have saved them', onPressed: _finish),
        ],
      );
    }

    final leave = Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Center(child: AppLink(_required ? 'Sign out' : 'Not now', onPressed: busy ? null : _leave)),
    );
    if (_key case final key?) {
      return AuthPage(
        key: const ValueKey('app'),
        title: 'Connect your app',
        message: 'In Google Authenticator or a similar app on your phone, add an account and choose to enter '
            'a setup key. Use ClassMaster as the name and this key:',
        children: [
          CopyBox(key.replaceAllMapped(RegExp('.{4}(?!\$)'), (m) => '${m[0]} '), copy: key),
          const SizedBox(height: 16),
          AppForm.narrow(
            action: 'Turn on',
            busy: busy,
            error: error,
            onSubmit: _confirm,
            children: [
              AppTextField(
                label: '6-digit code from the app',
                hint: '123 456',
                controller: _code,
                required: true,
                autofocus: true,
                autofillHints: const [AutofillHints.oneTimeCode],
              ),
            ],
          ),
          leave,
        ],
      );
    }

    return AuthPage(
      key: const ValueKey('password'),
      title: 'Two-step verification',
      message: _required
          ? 'Your school requires a second step when you sign in: a code from an app on your phone. '
              'Enter your password to set it up.'
          : 'When you sign in, you will also enter a code from an app on your phone. Enter your password to set it up.',
      children: [
        AppForm.narrow(
          action: 'Continue',
          busy: busy,
          error: error,
          onSubmit: _start,
          children: [
            AppTextField(
              label: 'Password',
              hint: 'Enter your password',
              controller: _password,
              required: true,
              password: true,
              autofocus: true,
              autofillHints: const [AutofillHints.password],
            ),
            if (GoogleSignIn.instance.isOn) const NoPasswordLink(),
          ],
        ),
        leave,
      ],
    );
  }
}
