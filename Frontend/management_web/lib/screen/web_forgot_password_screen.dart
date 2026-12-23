import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_widgets.dart';
import 'web_auth_page.dart';

class WebForgotPasswordScreen extends StatefulWidget {
  const WebForgotPasswordScreen({super.key});

  @override
  State<WebForgotPasswordScreen> createState() => _WebForgotPasswordScreenState();
}

class _WebForgotPasswordScreenState extends State<WebForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final email = _email.text.trim();
    if (email.isEmpty) {
      showMessage(context, 'Please enter your email address.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ApiService.instance.forgotPassword(email);
      if (mounted) Navigator.of(context).pushReplacementNamed('/check-email', arguments: email);
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => WebAuthPage(
        title: 'Reset your password',
        message: 'Enter your email and we will send you a reset link.',
        children: [
          DirectorTextField(
            label: 'Email address',
            hint: 'director@school.edu',
            controller: _email,
            onSubmitted: _send,
          ),
          const SizedBox(height: 18),
          WebAuthButton('Send reset link', busy: _busy, onPressed: _send),
          const SizedBox(height: 8),
          WebAuthLink('Back to sign in', onPressed: () => Navigator.of(context).pushReplacementNamed('/signin')),
        ],
      );
}
