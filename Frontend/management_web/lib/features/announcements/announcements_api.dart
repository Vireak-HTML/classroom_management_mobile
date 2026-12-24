import '../../core/api/api_service.dart';
import '../../core/format.dart';

String announcementAudience(Map<String, dynamic> a) => switch (a['audience']) {
      'teachers' => 'Teachers',
      'students' => 'Students',
      'parents' => 'Parents',
      _ => a['branch_id'] == null ? 'All branches' : 'Everyone in the branch',
    };

/// "2 h ago" once sent, or the date and time it is planned for.
String announcementTime(Map<String, dynamic> a) {
  if (a['status'] != 'scheduled') return formatRelativeTime((a['sent_at'] ?? a['created_at']) as String?);
  final at = DateTime.tryParse('${a['scheduled_at'] ?? ''}')?.toLocal();
  if (at == null) return 'Not sent';
  return '${formatShortDate(at.toIso8601String())}, ${clockTime(at.hour, at.minute)}';
}

extension AnnouncementsApi on ApiService {
  Future<List<Map<String, dynamic>>> getAnnouncements() async {
    final list = await get('/v1/announcements') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getAnnouncement(int id) async {
    return await get('/v1/announcements/$id') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createAnnouncement(Map<String, dynamic> body) async {
    return await post('/v1/announcements', body: body) as Map<String, dynamic>;
  }

  /// Returns how many people were notified.
  Future<int> resendAnnouncement(int id) async {
    final data = await post('/v1/announcements/$id/resend') as Map<String, dynamic>;
    return (data['sent_to'] as num?)?.toInt() ?? 0;
  }

  Future<void> deleteAnnouncement(int id) async {
    await delete('/v1/announcements/$id');
  }

  Future<void> markAnnouncementRead(int id) async {
    await post('/v1/announcements/$id/read');
  }
}
