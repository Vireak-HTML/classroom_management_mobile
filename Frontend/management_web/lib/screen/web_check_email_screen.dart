import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_widgets.dart';
import 'web_auth_page.dart';

/// Shown after asking for a reset link. The email address is the route argument.
class WebCheckEmailScreen extends StatefulWidget {
  const WebCheckEmailScreen({super.key});

  @override
  State<WebCheckEmailScreen> createState() => _WebCheckEmailScreenState();
}

class _WebCheckEmailScreenState extends State<WebCheckEmailScreen> {
  bool _busy = false;

  Future<void> _resend(String email) async {
    setState(() => _busy = true);
    try {
      await ApiService.instance.forgotPassword(email);
      if (mounted) showMessage(context, 'Reset link sent again.');
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ModalRoute.of(context)?.settings.arguments as String?;
    return WebAuthPage(
      title: 'Check your email',
      // Says "if", because the API does not reveal which addresses have an account.
      message: 'If ${email ?? 'your email'} has an account, a reset link is on its way. It works for 60 minutes. '
          'Look in your spam folder too.',
      children: [
        WebAuthButton('Back to sign in', onPressed: () => Navigator.of(context).pushReplacementNamed('/signin')),
        if (email != null) ...[
          const SizedBox(height: 8),
          WebAuthLink('Send the link again', onPressed: _busy ? null : () => _resend(email)),
        ],
      ],
    );
  }
}
