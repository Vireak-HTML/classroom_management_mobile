import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../widgets/button.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/tap.dart';
import 'auth_api.dart';
import 'auth_page.dart';

/// Shown after asking for a reset link.
class CheckEmailScreen extends StatelessWidget {
  final String? email;

  const CheckEmailScreen({super.key, this.email});

  Future<void> _resend(BuildContext context, String email) async {
    try {
      await ApiService.instance.forgotPassword(email);
      if (context.mounted) showMessage(context, 'Reset link sent again.');
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => AuthPage(
        title: 'Check your email',
        // Says "if", because the API does not reveal which addresses have an account.
        message: 'If ${email ?? 'your email'} has an account, a reset link is on its way. It works for 60 minutes. '
            'Look in your spam folder too.',
        children: [
          AppButton('Back to sign in', onPressed: () => context.go('/signin')),
          if (email case final email?) ...[
            const SizedBox(height: 8),
            Center(child: AppLink('Send the link again', onPressed: () => _resend(context, email))),
          ],
        ],
      );
}
