import '../../core/api/api_service.dart';

extension StaffApi on ApiService {
  Future<List<Map<String, dynamic>>> getStaff({int? branchId}) async {
    final list = await get('/v1/staff', query: {'branch_id': branchId}) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getStaffMember(int id) async {
    return await get('/v1/staff/$id') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createStaff(Map<String, dynamic> body) async {
    return await post('/v1/staff', body: body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateStaff(int id, Map<String, dynamic> body) async {
    return await patch('/v1/staff/$id', body: body) as Map<String, dynamic>;
  }

  /// Whoever has classes needs a [newTeacherId] to take them over.
  Future<void> deleteStaff(int id, {int? newTeacherId}) =>
      delete('/v1/staff/$id', query: {'new_teacher_id': newTeacherId});

  Future<void> inviteStaff(int id) => post('/v1/staff/$id/invite');

  Future<void> setStaffPassword(int id, {required String password, required String ownPassword}) =>
      post('/v1/staff/$id/password', body: {'password': password, 'current_password': ownPassword});

  Future<void> resetTwoStep(int staffId) => delete('/v1/staff/$staffId/two-factor');
}
