import 'dart:typed_data';

void saveFile(String fileName, Uint8List bytes, {String mimeType = 'text/csv'}) {
  throw UnsupportedError('File downloads are only available in the browser.');
}

void openEmail(String address) {
  throw UnsupportedError('Email links are only available in the browser.');
}

/// What someone chooses in a test.
Uint8List? photoToPick;

Future<Uint8List?> pickPhoto() async => photoToPick;

String? _token;

String? readToken() => _token;

void writeToken(String? token) => _token = token;

final _preferences = <String, String>{};

String? readPreference(String name) => _preferences[name];

void writePreference(String name, String value) => _preferences[name] = value;

String? pushPermission() => null;

Future<Map<String, dynamic>?> subscribeToPush(String key) async => null;

void onPush(void Function() callback) {}
