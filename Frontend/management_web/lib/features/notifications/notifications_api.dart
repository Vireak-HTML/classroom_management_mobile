import '../../core/api/api_service.dart';

extension NotificationsApi on ApiService {
  Future<List<Map<String, dynamic>>> getNotifications() async {
    final list = await get('/v1/notifications') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> markNotificationRead(int id) async {
    await post('/v1/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await post('/v1/notifications/read-all');
  }

  /// Tells the server where to send news for this browser, until this session ends.
  Future<void> registerBrowser(Map<String, dynamic> subscription) async {
    await put('/v1/account/push', body: {'subscription': subscription});
  }
}
