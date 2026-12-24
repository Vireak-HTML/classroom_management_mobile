import '../../core/api/api_service.dart';

extension DashboardApi on ApiService {
  Future<Map<String, dynamic>> getDashboard({int? branchId}) async {
    final data = await get('/v1/director/dashboard', query: {
      'branch_id': branchId,
    }) as Map<String, dynamic>;
    pendingApprovalsCount.value = (data['pending_approvals_count'] as num?)?.toInt() ?? 0;
    return data;
  }
}
