import 'package:flutter/semantics.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/api/api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Without this, people who use a screen reader first have to find a hidden button.
  SemanticsBinding.instance.ensureSemantics();
  await dotenv.load(fileName: '.env');
  ApiService.instance.readSavedSession();
  runApp(const ClassMasterWebApp());
}
