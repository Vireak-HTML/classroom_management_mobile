import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

void saveFile(String fileName, Uint8List bytes, {String mimeType = 'text/csv'}) {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName;
  web.document.body!.append(link);
  link.click();
  link.remove();
  web.URL.revokeObjectURL(url);
}

/// Opens the user's email app with a new message.
void openEmail(String address) {
  web.window.location.href = Uri(scheme: 'mailto', path: address).toString();
}

const _tokenKey = 'classmaster.token';

/// Session storage survives a page refresh and is cleared when the tab is closed.
String? readToken() => web.window.sessionStorage.getItem(_tokenKey);

void writeToken(String? token) {
  if (token == null) {
    web.window.sessionStorage.removeItem(_tokenKey);
  } else {
    web.window.sessionStorage.setItem(_tokenKey, token);
  }
}

/// Choices about how the portal looks. They stay in this browser and hold nothing personal.
String? readPreference(String name) => web.window.localStorage.getItem('classmaster.$name');

void writePreference(String name, String value) => web.window.localStorage.setItem('classmaster.$name', value);
