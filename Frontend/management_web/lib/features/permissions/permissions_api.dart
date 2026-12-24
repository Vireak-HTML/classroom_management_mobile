import '../../core/api/api_service.dart';

extension PermissionsApi on ApiService {
  Future<List<Map<String, dynamic>>> getRolesPermissions() async {
    final list = await get('/v1/roles-permissions') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> updateRolesPermissions(
    List<Map<String, dynamic>> permissions,
  ) async {
    final list = await put('/v1/roles-permissions', body: {'permissions': permissions}) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }
}
