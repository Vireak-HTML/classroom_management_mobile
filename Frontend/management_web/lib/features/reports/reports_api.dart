import 'dart:typed_data';

import '../../core/api/api_service.dart';

extension ReportsApi on ApiService {
  Future<List<Map<String, dynamic>>> getReports() async {
    final list = await get('/v1/reports') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createReport({required String reportType, int? branchId, int? termId}) async {
    return await post('/v1/reports', body: {
      'report_type': reportType,
      'branch_id': branchId,
      'term_id': termId,
    }) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getReport(int id) async {
    return await get('/v1/reports/$id') as Map<String, dynamic>;
  }

  /// Creates a report with a CSV file. Without a [termId] it covers all dates.
  Future<Map<String, dynamic>> exportReport({required String reportType, int? termId}) async =>
      await post('/v1/reports/export', body: {
        'report_type': reportType,
        'format': 'csv',
        'term_id': ?termId,
      }) as Map<String, dynamic>;

  /// The CSV file itself.
  Future<Uint8List> downloadReport(int id) => getBytes('/v1/reports/$id/download');

  Future<List<Map<String, dynamic>>> getReportSchedules() async {
    final list = await get('/v1/reports/schedules') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createReportSchedule(Map<String, dynamic> body) async {
    return await post('/v1/reports/schedules', body: body) as Map<String, dynamic>;
  }

  Future<void> deleteReportSchedule(int id) async {
    await delete('/v1/reports/schedules/$id');
  }
}
