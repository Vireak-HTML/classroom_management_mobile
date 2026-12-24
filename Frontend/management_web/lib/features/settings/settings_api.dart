import '../../core/api/api_service.dart';

extension SettingsApi on ApiService {
  Future<Map<String, dynamic>> getSchoolSettings() async {
    final data = await get('/v1/settings/school');
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateSchoolSettings(Map<String, dynamic> body) async {
    final data = await put('/v1/settings/school', body: body);
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> getAcademicYears() async {
    final list = await get('/v1/settings/academic-years') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createAcademicYear(String label, {bool isCurrent = false}) async {
    return await post('/v1/settings/academic-years', body: {
      'label': label,
      'is_current': isCurrent,
    }) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> setCurrentAcademicYear(int id) async {
    return await patch('/v1/settings/academic-years/$id', body: {'is_current': true}) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createTerm(Map<String, dynamic> body) async {
    return await post('/v1/settings/terms', body: body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTerm(int id, Map<String, dynamic> body) async {
    return await patch('/v1/settings/terms/$id', body: body) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> getSessions() async {
    final list = await get('/v1/account/sessions') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await post('/v1/account/password', body: {
      'current_password': currentPassword,
      'password': newPassword,
      'password_confirmation': confirmPassword,
    });
  }

  Future<Map<String, dynamic>> updatePreferences({
    String? appearance,
    String? language,
    Map<String, dynamic>? notificationPreferences,
  }) async {
    final body = <String, dynamic>{};
    if (appearance != null) body['appearance'] = appearance;
    if (language != null) body['language'] = language;
    if (notificationPreferences != null) {
      body['notification_preferences'] = notificationPreferences;
    }
    final data = await patch('/v1/account/preferences', body: body) as Map<String, dynamic>;
    currentUser = {...?currentUser, ...data};
    return data;
  }
}
