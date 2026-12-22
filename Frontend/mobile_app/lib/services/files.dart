import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';

/// The same types and size the API accepts.
const _uploadTypes = [
  'pdf', 'doc', 'docx', 'ppt', 'pptx', 'xls', 'xlsx', 'csv', 'txt', //
  'png', 'jpg', 'jpeg', 'webp', 'mp4', 'mov',
];
const _maxUploadBytes = 20 * 1024 * 1024;

typedef PickedFile = ({String name, Uint8List bytes});

/// Phone pickers and the browser. Tests replace [instance].
class Files {
  static Files instance = Files();

  Future<PickedFile?> pick({List<String> types = _uploadTypes}) async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: types);
    if (file == null) return null;
    if ((await file.length() ?? 0) > _maxUploadBytes) {
      throw const ApiException(413, 'Choose a file smaller than 20 MB.');
    }
    return (name: file.name, bytes: await file.readAsBytes());
  }

  /// Photos are made smaller, so a camera picture fits the 5 MB the API accepts.
  Future<PickedFile?> photo({required bool camera}) async {
    final photo = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    return photo == null ? null : (name: photo.name, bytes: await photo.readAsBytes());
  }

  /// Asks where to keep the file. Returns false when the person cancels.
  Future<bool> save(String name, Uint8List bytes, {required String mimeType}) async =>
      await FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: mimeType) != null;

  Future<void> openLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !const ['http', 'https'].contains(uri.scheme) || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw const ApiException(0, "This link can't be opened on your phone.");
    }
  }
}

/// Uploads a file and returns its address.
Future<String> upload(PickedFile file) async {
  final result = await Api.instance.sendFile('/uploads', field: 'file', name: file.name, bytes: file.bytes);
  return (result as Json)['url'] as String;
}
