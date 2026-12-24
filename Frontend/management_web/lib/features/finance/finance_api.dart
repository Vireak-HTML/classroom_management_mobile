import '../../core/api/api_service.dart';

extension FinanceApi on ApiService {
  Future<Map<String, dynamic>> getFinanceSummary({int? branchId}) async {
    return await get('/v1/finance/summary', query: {'branch_id': branchId}) as Map<String, dynamic>;
  }
}
