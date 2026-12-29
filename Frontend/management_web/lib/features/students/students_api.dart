import '../../core/api/api_service.dart';
import '../../core/json.dart';

/// A student without an email signs in with their student number, and has a made-up address.
String ownEmailOf(Map<String, dynamic> student) {
  final email = textOr(student['email'], '');
  return email.endsWith('.invalid') ? '' : email;
}

extension StudentsApi on ApiService {
  Future<List<Map<String, dynamic>>> getStudents({int? branchId, String? gradeLevel}) async {
    final list = await get('/v1/students', query: {
      'branch_id': branchId,
      'grade_level': gradeLevel,
    }) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getStudent(int id) async {
    return await get('/v1/students/$id') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createStudent(Map<String, dynamic> body) async {
    return await post('/v1/students', body: body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateStudent(int id, Map<String, dynamic> body) async {
    return await patch('/v1/students/$id', body: body) as Map<String, dynamic>;
  }

  Future<void> deleteStudent(int id) => delete('/v1/students/$id');

  Future<void> inviteStudent(int id) => post('/v1/students/$id/invite');

  Future<void> setStudentPassword(int id, {required String password, required String ownPassword}) =>
      post('/v1/students/$id/password', body: {'password': password, 'current_password': ownPassword});

  Future<Map<String, dynamic>> getStudentsSummary({int? branchId}) async {
    return await get('/v1/students/summary', query: {'branch_id': branchId}) as Map<String, dynamic>;
  }
}
