import '../../core/api/api_service.dart';

extension AcademicsApi on ApiService {
  Future<Map<String, dynamic>> getAcademics({int? branchId}) async {
    return await get('/v1/academics', query: {'branch_id': branchId}) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createClass(Map<String, dynamic> body) async {
    return await post('/v1/classes', body: body) as Map<String, dynamic>;
  }
}
