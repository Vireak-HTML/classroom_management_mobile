import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real font, so texts are as wide as on a phone and overflow is found.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const styles = ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf'];
  final fonts = Directory('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts');
  final loader = FontLoader('Roboto');
  for (final file in fonts.listSync().whereType<File>()) {
    if (styles.contains(file.uri.pathSegments.last.toLowerCase())) {
      loader.addFont(file.readAsBytes().then((bytes) => ByteData.view(bytes.buffer)));
    }
  }
  await loader.load();
  await testMain();
}
