import 'package:material_ui/material_ui.dart';

import '../core/api/api_service.dart';
import '../core/theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/states.dart';
import 'idle_sign_out.dart';
import 'router.dart';

class ClassMasterWebApp extends StatefulWidget {
  /// The first page, for tests. The browser's address decides otherwise.
  final String? initialRoute;

  const ClassMasterWebApp({super.key, this.initialRoute});

  @override
  State<ClassMasterWebApp> createState() => _ClassMasterWebAppState();
}

class _ClassMasterWebAppState extends State<ClassMasterWebApp> {
  late final _router = buildRouter(initialRoute: widget.initialRoute);

  /// After a refresh there is a session, but its user has to be loaded before any page.
  late bool _restoring = ApiService.instance.needsRestore;
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    ApiService.instance
      ..onSessionEnded = (() => _showSignIn(ApiService.instance.endedReason ?? 'You were signed out. Sign in again to continue.'))
      ..onTwoStepRequired = (() => _router.go('/two-step-setup'));
    if (_restoring) _restore();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    setState(() => _restoreError = null);
    try {
      await ApiService.instance.restoreSession();
      if (mounted) setState(() => _restoring = false);
    } catch (e) {
      if (mounted) setState(() => _restoreError = describeError(e));
    }
  }

  /// Signing in again returns to the same page.
  void _showSignIn(String notice) {
    if (!_restoring) _router.go(signInAddress(next: _router.state.uri), extra: notice);
  }

  Future<void> _signOutIdle() async {
    final minutes = ApiService.instance.autoSignOutMinutes;
    try {
      await ApiService.instance.logout();
    } catch (_) {
      // Already signed out here; the server ends the idle session by itself.
    }
    _showSignIn('You were signed out after $minutes minutes without activity.');
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'ClassMaster',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: _router,
        builder: (context, child) {
          if (!_restoring) return IdleSignOut(onIdle: _signOutIdle, child: child!);
          return Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _restoreError == null
                      ? const AppLoading()
                      : AppError(message: _restoreError!, onRetry: _restore),
                ),
              ),
            ),
          );
        },
      );
}
