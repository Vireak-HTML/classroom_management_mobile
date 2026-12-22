import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:material_ui/material_ui.dart';

import 'router/app_router.dart';
import 'services/api.dart';
import 'services/data.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load();
  runApp(const ClassMasterApp());
}

class ClassMasterApp extends StatefulWidget {
  const ClassMasterApp({super.key});

  @override
  State<ClassMasterApp> createState() => _ClassMasterAppState();
}

class _ClassMasterAppState extends State<ClassMasterApp> {
  final _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Api.instance,
        builder: (context, _) {
          final user = Api.instance.user;
          return MaterialApp.router(
            title: 'ClassMaster',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: switch (user?['appearance']) {
              'dark' => ThemeMode.dark,
              'system' => ThemeMode.system,
              _ => ThemeMode.light,
            },
            routerConfig: _router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: _textScaler(context, asNum(user?['text_scale']))),
              child: child!,
            ),
          );
        },
      );

  /// The size chosen under Appearance, on top of the phone's own text size.
  TextScaler _textScaler(BuildContext context, num? choice) {
    final system = MediaQuery.textScalerOf(context).scale(14) / 14;
    return TextScaler.linear((system * textScaleFor(choice)).clamp(0.8, 1.8));
  }
}
