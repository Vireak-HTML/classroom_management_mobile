import 'dart:typed_data';

import '../../core/api/api_service.dart';

/// What people change about themselves.
extension ProfileApi on ApiService {
  Future<void> updateProfile(Map<String, dynamic> body) async =>
      updateUser(await patch('/v1/account/profile', body: body));

  Future<void> savePhoto(Uint8List jpeg) async =>
      updateUser(await sendFile('/v1/account/avatar', field: 'photo', name: 'photo.jpg', bytes: jpeg));

  Future<void> removePhoto() async => updateUser(await delete('/v1/account/avatar'));
}
