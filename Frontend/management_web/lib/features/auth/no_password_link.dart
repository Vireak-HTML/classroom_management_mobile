import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/tap.dart';
import 'auth_api.dart';

/// Below a field for someone's own password: who only uses Google has none. Only for a portal with
/// Google sign-in.
class NoPasswordLink extends StatefulWidget {
  const NoPasswordLink({super.key});

  @override
  State<NoPasswordLink> createState() => _NoPasswordLinkState();
}

class _NoPasswordLinkState extends State<NoPasswordLink> {
  bool _busy = false;

  Future<void> _send() async {
    final email = ApiService.instance.currentUser!['email'] as String;
    setState(() => _busy = true);
    try {
      await ApiService.instance.forgotPassword(email);
      if (mounted) showMessage(context, 'We sent a link to $email. Choose a new password there.');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: AppLink('No password yet, or forgot it?', onPressed: _busy ? null : _send),
      );
}
