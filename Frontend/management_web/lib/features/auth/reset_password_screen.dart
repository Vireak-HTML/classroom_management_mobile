import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../widgets/button.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import 'auth_api.dart';
import 'auth_page.dart';

/// Opened from an invite or a "forgot password" email, by portal users and by teachers and students.
class ResetPasswordScreen extends StatefulWidget {
  /// The token and the email address, from the link in the email.
  final Map<String, String> link;

  const ResetPasswordScreen({super.key, required this.link});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> with FormSending {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  Map<String, dynamic>? _saved;

  bool get _invite => widget.link['invite'] == '1';

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() => send(() async {
        _saved = await ApiService.instance.resetPassword(
          token: widget.link['token']!,
          email: widget.link['email']!,
          password: _password.text,
          confirmPassword: _confirm.text,
          invite: _invite,
        );
        // Whoever was signed in here before should not stay signed in for the new person.
        ApiService.instance.endSession();
      });

  @override
  Widget build(BuildContext context) {
    if (_saved case final saved?) {
      final portal = const ['school_director', 'branch_manager'].contains(saved['role']);
      return AuthPage(
        title: 'Password saved',
        message: portal
            ? 'You can sign in to the portal now.'
            : 'Open the ClassMaster app on your phone and sign in with ${textOr(saved['sign_in'], 'your email')} '
                'and your new password.',
        children: [if (portal) AppButton('Sign in', onPressed: () => context.go('/signin'))],
      );
    }
    if (widget.link['token'] == null || widget.link['email'] == null) {
      return AuthPage(
        title: 'This link is not complete',
        message: 'Open the link from the email again, or ask for a new one.',
        children: [AppButton('Send a new link', onPressed: () => context.go('/forgot-password'))],
      );
    }
    return AuthPage(
      title: _invite ? 'Welcome to ClassMaster' : 'Choose a new password',
      message: _invite ? 'Choose a password to start using your account.' : 'You will be signed out on other devices.',
      children: [
        AppForm.narrow(
          action: 'Save password',
          busy: busy,
          error: error,
          onSubmit: _save,
          children: [...newPasswordFields(_password, _confirm)],
        ),
      ],
    );
  }
}

/// A new password and its repetition, with the rules for them.
List<Widget> newPasswordFields(TextEditingController password, TextEditingController confirm) => [
      AppTextField(
        label: 'New password',
        hint: 'At least 8 characters',
        controller: password,
        required: true,
        password: true,
        autofillHints: const [AutofillHints.newPassword],
        check: (text) => text.length < 8 ? 'Use at least 8 characters.' : null,
      ),
      AppTextField(
        label: 'Repeat the password',
        hint: 'Type it again',
        controller: confirm,
        required: true,
        password: true,
        autofillHints: const [AutofillHints.newPassword],
        check: (text) => text != password.text ? 'The two passwords are not the same.' : null,
      ),
    ];
