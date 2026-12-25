import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../widgets/ui.dart';
import 'auth_page.dart';

/// Shown while the saved session is looked up. The router moves on by itself.
class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  Object? _error;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      await Api.instance.restore();
    } on Exception catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        body: Center(
          child: _error == null
              ? const Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: Space.xl,
                  children: [LogoBox(), CircularProgressIndicator(semanticsLabel: 'Starting'), SlowNote()],
                )
              : LoadFailed(
                  _error!,
                  onRetry: () {
                    setState(() => _error = null);
                    _restore();
                  },
                  other: LinkButton('Sign out', onPressed: Api.instance.signOut),
                ),
        ),
      );
}
