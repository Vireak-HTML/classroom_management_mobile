import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs before every test file. The fonts of the portal make the text as wide as in a browser,
/// so a test fails when something does not fit.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(File('fonts/Roboto-$weight.ttf').readAsBytes().then(ByteData.sublistView));
  }
  await roboto.load();
  await testMain();
}
