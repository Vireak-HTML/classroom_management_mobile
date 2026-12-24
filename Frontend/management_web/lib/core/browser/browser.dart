/// Browser-only actions. The stub keeps the app and its tests compiling off the web.
library;

export 'browser_stub.dart' if (dart.library.js_interop) 'browser_web.dart';
