import '../../core/api/api_service.dart';
import '../../core/json.dart';

extension ApprovalsApi on ApiService {
  Future<List<Map<String, dynamic>>> getApprovals({String? status}) async {
    final list = await get('/v1/approvals', query: {'status': status}) as List<dynamic>;
    final items = list.cast<Map<String, dynamic>>();
    if (status == null || status == 'all') {
      pendingApprovalsCount.value = items.where((e) => e['status'] == 'pending').length;
    } else if (status == 'pending') {
      pendingApprovalsCount.value = items.length;
    }
    return items;
  }

  /// One request. The API has no address for a single one, so it comes from the list.
  Future<Map<String, dynamic>> getApproval(int id) async {
    final request = (await getApprovals()).where((r) => asInt(r['id']) == id).firstOrNull;
    return request ?? (throw const ApiException(404, 'This request was not found.'));
  }

  Future<Map<String, dynamic>> approveRequest(int id, {String? note}) async {
    return await post('/v1/approvals/$id/approve', body: {
      if (note != null && note.isNotEmpty) 'director_note': note,
    }) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> rejectRequest(int id, {required String note}) async {
    return await post('/v1/approvals/$id/reject', body: {
      'director_note': note,
    }) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> askInfoRequest(int id, {required String note}) async {
    return await post('/v1/approvals/$id/ask-info', body: {
      'director_note': note,
    }) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createRequest(Map<String, dynamic> body) async {
    return await post('/v1/approvals', body: body) as Map<String, dynamic>;
  }

  /// Answers the Director's question, which puts the request back in their queue.
  Future<Map<String, dynamic>> replyToRequest(int id, {required String reply}) async {
    return await post('/v1/approvals/$id/reply', body: {'requester_reply': reply}) as Map<String, dynamic>;
  }
}
