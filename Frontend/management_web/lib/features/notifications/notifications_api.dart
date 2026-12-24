import '../../core/api/api_service.dart';

extension NotificationsApi on ApiService {
  Future<List<Map<String, dynamic>>> getNotifications() async {
    final list = await get('/v1/notifications') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> markNotificationRead(int id) async {
    await post('/v1/notifications/$id/read');
  }
}
