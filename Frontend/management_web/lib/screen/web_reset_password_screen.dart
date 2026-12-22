import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_widgets.dart';
import 'web_auth_page.dart';

/// Opened from an invite or a "forgot password" email, by portal users and by teachers and
/// students. The link's token and email arrive as the route arguments.
class WebResetPasswordScreen extends StatefulWidget {
  const WebResetPasswordScreen({super.key});

  @override
  State<WebResetPasswordScreen> createState() => _WebResetPasswordScreenState();
}

class _WebResetPasswordScreenState extends State<WebResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  Map<String, dynamic>? _saved;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save(Map<String, dynamic> link) async {
    if (_busy) return;
    if (_password.text.length < 8) {
      showMessage(context, 'Use at least 8 characters.');
      return;
    }
    if (_password.text != _confirm.text) {
      showMessage(context, 'The two passwords are not the same.');
      return;
    }
    setState(() => _busy = true);
    try {
      final saved = await ApiService.instance.resetPassword(
        token: '${link['token']}',
        email: '${link['email']}',
        password: _password.text,
        confirmPassword: _confirm.text,
        invite: link['invite'] == '1',
      );
      // Whoever was signed in here before should not stay signed in for the new person.
      ApiService.instance.endSession();
      if (mounted) setState(() => _saved = saved);
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openSignIn() => Navigator.of(context).pushNamedAndRemoveUntil('/signin', (_) => false);

  @override
  Widget build(BuildContext context) {
    final link = asMap(ModalRoute.of(context)?.settings.arguments);
    final saved = _saved;
    if (saved != null) {
      final portal = const ['school_director', 'branch_manager'].contains(saved['role']);
      return WebAuthPage(
        title: 'Password saved',
        message: portal
            ? 'You can sign in to the portal now.'
            : 'Open the ClassMaster app on your phone and sign in with ${textOr(saved['sign_in'], 'your email')} '
                'and your new password.',
        children: [if (portal) WebAuthButton('Sign in', onPressed: _openSignIn)],
      );
    }
    if (link['token'] == null || link['email'] == null) {
      return WebAuthPage(
        title: 'This link is not complete',
        message: 'Open the link from the email again, or ask for a new one.',
        children: [
          WebAuthButton(
            'Send a new link',
            onPressed: () => Navigator.of(context).pushReplacementNamed('/forgot-password'),
          ),
        ],
      );
    }
    final invite = link['invite'] == '1';
    return WebAuthPage(
      title: invite ? 'Welcome to ClassMaster' : 'Choose a new password',
      message: invite ? 'Choose a password to start using your account.' : 'You will be signed out on other devices.',
      children: [
        DirectorTextField(
          label: 'New password',
          hint: 'At least 8 characters',
          controller: _password,
          obscure: true,
          onSubmitted: () => _save(link),
        ),
        const SizedBox(height: 14),
        DirectorTextField(
          label: 'Repeat the password',
          hint: 'Type it again',
          controller: _confirm,
          obscure: true,
          onSubmitted: () => _save(link),
        ),
        const SizedBox(height: 18),
        WebAuthButton('Save password', busy: _busy, onPressed: () => _save(link)),
      ],
    );
  }
}
