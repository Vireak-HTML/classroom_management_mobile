import '../../core/api/api_service.dart';
import '../../core/json.dart';

/// The branches as options of a dropdown.
List<({int value, String label})> branchOptions(List<Map<String, dynamic>> branches) =>
    [for (final b in branches) (value: asInt(b['id'])!, label: textOr(b['name']))];

extension BranchesApi on ApiService {
  Future<List<Map<String, dynamic>>> getBranches() async {
    final list = await get('/v1/branches') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getBranch(int id) async {
    return await get('/v1/branches/$id') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createBranch(Map<String, dynamic> body) async {
    return await post('/v1/branches', body: body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateBranch(int id, Map<String, dynamic> body) async {
    return await patch('/v1/branches/$id', body: body) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> getBranchTeachers(int id) async {
    final list = await get('/v1/branches/$id/teachers') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getBranchStudents(int id) async {
    final list = await get('/v1/branches/$id/students') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getBranchFinance(int id) async {
    return await get('/v1/branches/$id/finance') as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> getBranchPermissions(int id) async {
    final list = await get('/v1/branches/$id/permissions') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  /// Every key sent here is stored as an override for the branch, so send only changed ones.
  Future<List<Map<String, dynamic>>> updateBranchPermissions(int id, Map<String, bool> changes) async {
    final list = await put('/v1/branches/$id/permissions', body: {
      'permissions': [
        for (final e in changes.entries) {'permission_key': e.key, 'allowed': e.value},
      ],
    }) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> resetBranchPermissions(int id) async {
    final list = await delete('/v1/branches/$id/permissions') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }
}
