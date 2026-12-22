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
