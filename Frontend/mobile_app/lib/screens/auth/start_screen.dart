import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';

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
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: _error == null
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [LogoBox(), SizedBox(height: 24), CircularProgressIndicator()],
                  )
                : EmptyNote(
                    describeError(_error!),
                    icon: Icons.cloud_off_outlined,
                    action: Column(
                      children: [
                        AppButton('Try again', compact: true, onPressed: () {
                          setState(() => _error = null);
                          _restore();
                        }),
                        LinkButton('Sign out', onPressed: Api.instance.signOut),
                      ],
                    ),
                  ),
          ),
        ),
      );
}
