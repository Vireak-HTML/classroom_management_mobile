import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import 'browser.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  String? _token;
  Map<String, dynamic>? currentUser;
  final ValueNotifier<int> pendingApprovalsCount = ValueNotifier<int>(0);

  /// Normalizes API_BASE_URL to always end at `/api` (without trailing `/` or `/v1`).
  String get baseUrl {
    var url = dotenv.env['API_BASE_URL']?.trim() ?? 'http://localhost:8000/api';
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (url.endsWith('/v1')) {
      url = url.substring(0, url.length - 3);
    }
    return url.endsWith('/api') ? url : '$url/api';
  }

  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  bool get isDirector => (currentUser?['role'] as String?) == 'school_director';

  String get userName {
    final name = (currentUser?['name'] as String?)?.trim();
    if (name != null && name.isNotEmpty) return name;
    return roleLabel;
  }

  String get roleLabel {
    return switch (currentUser?['role'] as String?) {
      'school_director' => 'School Director',
      'branch_manager' => 'Branch Manager',
      'staff' => 'Staff',
      'teacher' => 'Teacher',
      'student' => 'Student',
      _ => 'User',
    };
  }

  String get branchLabel {
    if (isDirector) return 'All branches';
    final branch = currentUser?['branch'];
    if (branch is Map && branch['name'] != null) {
      return branch['name'].toString();
    }
    return 'Assigned branch';
  }

  String get userInitials {
    final parts = userName.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'CM';
    if (parts.length == 1) {
      final w = parts.first;
      return w.substring(0, w.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, dynamic>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$cleanPath');
    if (queryParameters == null || queryParameters.isEmpty) return uri;
    final filtered = <String, String>{};
    for (final entry in queryParameters.entries) {
      if (entry.value != null && entry.value.toString().isNotEmpty) {
        filtered[entry.key] = entry.value.toString();
      }
    }
    return filtered.isEmpty ? uri : uri.replace(queryParameters: filtered);
  }

  dynamic _handleResponse(http.Response response) {
    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Request failed (${response.statusCode})';
      if (data is Map) {
        if (data['errors'] is Map && (data['errors'] as Map).isNotEmpty) {
          final first = (data['errors'] as Map).values.first;
          if (first is List && first.isNotEmpty) {
            message = first.first.toString();
          } else if (first != null) {
            message = first.toString();
          }
        } else if (data['message'] != null) {
          message = data['message'].toString();
        }
      }
      throw ApiException(response.statusCode, message);
    }

    return data;
  }

  /// Free hosting can need a minute to wake up, so this waits longer than usual.
  static const _timeout = Duration(seconds: 90);

  Future<http.Response> _request(String method, String path, {Map<String, dynamic>? query, Object? body}) async {
    final request = http.Request(method, _uri(path, query))..headers.addAll(_headers);
    if (body != null) request.body = jsonEncode(body);
    final client = http.Client();
    try {
      return await http.Response.fromStream(await client.send(request).timeout(_timeout));
    } finally {
      client.close();
    }
  }

  Future<dynamic> _send(String method, String path, {Map<String, dynamic>? query, Object? body}) async {
    final token = _token;
    final response = await _request(method, path, query: query, body: body);
    // The session ended on the server: signed out elsewhere, or idle for too long.
    if (response.statusCode == 401 && token != null && token == _token && !path.startsWith('/v1/auth/log')) {
      endSession();
      onSessionEnded?.call();
    }
    // The Director has just made two-step verification a requirement.
    if (response.statusCode == 403 && !mustSetUpTwoStep && response.body.contains('"two_factor_setup_required":true')) {
      currentUser = {...?currentUser, 'two_factor_setup_required': true};
      onTwoStepRequired?.call();
    }
    return _handleResponse(response);
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) => _send('GET', path, query: query);

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) => _send('POST', path, body: body);

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) => _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) => _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  // ── Auth & Account ──────────────────────────────────────────────────────────

  /// Returns null once signed in. With two-step verification it returns a challenge, which
  /// [loginWithCode] needs together with the code.
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final data = await post('/v1/auth/login', body: {
      'email': email,
      'password': password,
    }) as Map<String, dynamic>;
    if (data['two_factor_required'] == true) return data['challenge'] as String;
    await _startSession(data);
    return null;
  }

  Future<void> loginWithCode({required String challenge, required String code}) async {
    final data = await post('/v1/auth/two-factor', body: {'challenge': challenge, 'code': code});
    await _startSession(data as Map<String, dynamic>);
  }

  Future<void> _startSession(Map<String, dynamic> data) async {
    final user = data['user'] as Map<String, dynamic>?;
    _token = data['token'] as String?;
    if (!_isPortalRole(user)) {
      try {
        await logout();
      } catch (_) {
        endSession();
      }
      throw const ApiException(
        403,
        'This portal is only for School Directors and Branch Managers. Please use the mobile app.',
      );
    }

    writeToken(_token);
    currentUser = user;
  }

  static bool _isPortalRole(Map<String, dynamic>? user) =>
      const ['school_director', 'branch_manager'].contains(user?['role']);

  /// True when the page was refreshed: there is a session, but its user is not loaded yet.
  bool get needsRestore => isAuthenticated && currentUser == null;

  void readSavedSession() => _token = readToken();

  /// Loads the user of a saved session. A session that has ended is dropped; other
  /// failures are thrown, so the page can offer to try again.
  Future<void> restoreSession() async {
    try {
      if (!_isPortalRole(await me())) endSession();
    } on ApiException catch (e) {
      if (e.statusCode != 401) rethrow;
      endSession();
    }
  }

  Future<Map<String, dynamic>> me() async {
    final data = await get('/v1/auth/me') as Map<String, dynamic>;
    currentUser = data;
    return data;
  }

  /// Called when the server no longer accepts the session.
  VoidCallback? onSessionEnded;

  /// Called when the server wants two-step verification set up before anything else.
  VoidCallback? onTwoStepRequired;

  void endSession() {
    _token = null;
    currentUser = null;
    writeToken(null);
    pendingApprovalsCount.value = 0;
  }

  Future<void> logout() async {
    try {
      if (isAuthenticated) await post('/v1/auth/logout');
    } finally {
      endSession();
    }
  }

  Future<void> logoutAll() async {
    try {
      await post('/v1/auth/logout-all');
    } finally {
      endSession();
    }
  }

  /// Minutes without activity before the portal signs out; 0 means never.
  int get autoSignOutMinutes => (currentUser?['auto_sign_out_minutes'] as num?)?.toInt() ?? 0;

  /// Whether a Roles & Permissions switch allows something. With [view], read-only access
  /// is enough. The API checks this too; the portal only hides what would be refused.
  bool can(String permission, {bool view = false}) {
    if (isDirector) return true;
    final permissions = currentUser?['permissions'];
    final level = permissions is Map ? permissions[permission] : null;
    return level == 'edit' || (view && level == 'view');
  }

  static const _pagePermissions = {
    '/director/branches/teachers': 'manage_teachers_staff',
    '/director/branches/students': 'manage_students_enrollment',
    '/director/branches/finance': 'view_finance',
    '/director/staff': 'manage_teachers_staff',
    '/director/students': 'manage_students_enrollment',
    '/director/finance': 'view_finance',
  };

  bool canOpen(String route) {
    if (route == '/director/dashboard') {
      return can('view_branch_dashboard', view: true) || can('view_school_dashboard', view: true);
    }
    if (route == '/director/branches/add') return isDirector;
    if (route == '/director/staff/add') return can('hire_new_teachers');
    for (final page in _pagePermissions.entries) {
      if (route.startsWith(page.key)) return can(page.value, view: true);
    }
    return true;
  }

  String get homeRoute => canOpen('/director/dashboard') ? '/director/dashboard' : '/director/branches';

  Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String email,
    required String password,
    required String confirmPassword,
    required bool invite,
  }) async {
    return await post('/v1/auth/reset-password', body: {
      'token': token,
      'email': email,
      'password': password,
      'password_confirmation': confirmPassword,
      'invite': invite,
    }) as Map<String, dynamic>;
  }

  Future<void> forgotPassword(String email) async {
    await post('/v1/auth/forgot-password', body: {'email': email});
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

  // Two-step verification

  bool get mustSetUpTwoStep => currentUser?['two_factor_setup_required'] == true;
  bool get isTwoStepOn => currentUser?['two_factor_enabled'] == true;
  bool get isTwoStepMandatory => currentUser?['two_factor_mandatory'] == true;

  /// Returns the key to enter in the authenticator app.
  Future<String> startTwoStep(String password) async =>
      (await post('/v1/account/two-factor', body: {'password': password}))['secret'] as String;

  /// Turns it on and returns the backup codes.
  Future<List<String>> confirmTwoStep(String code) async {
    final data = await post('/v1/account/two-factor/confirm', body: {'code': code});
    currentUser = {...?currentUser, 'two_factor_enabled': true, 'two_factor_setup_required': false};
    return (data['backup_codes'] as List).cast<String>();
  }

  Future<List<String>> newBackupCodes(String code) async =>
      ((await post('/v1/account/two-factor/backup-codes', body: {'code': code}))['backup_codes'] as List).cast<String>();

  Future<void> turnOffTwoStep(String code) async {
    await post('/v1/account/two-factor/turn-off', body: {'code': code});
    currentUser = {...?currentUser, 'two_factor_enabled': false};
  }

  Future<void> resetTwoStep(int staffId) => delete('/v1/staff/$staffId/two-factor');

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

  // ── Dashboard & Search ──────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDashboard({int? branchId}) async {
    final data = await get('/v1/director/dashboard', query: {
      'branch_id': branchId,
    }) as Map<String, dynamic>;
    pendingApprovalsCount.value = (data['pending_approvals_count'] as num?)?.toInt() ?? 0;
    return data;
  }

  Future<Map<String, dynamic>> search(String query) async {
    return await get('/v1/director/search', query: {'q': query}) as Map<String, dynamic>;
  }

  // ── Branches ────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getBranches() async {
    final list = await get('/v1/branches') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getBranch(int id) async {
    return await get('/v1/branches/$id') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createBranch(Map<String, dynamic> body) async {
    return await post('/v1/branches', body: body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateBranch(int id, Map<String, dynamic> body) async {
    return await patch('/v1/branches/$id', body: body) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> getBranchTeachers(int id) async {
    final list = await get('/v1/branches/$id/teachers') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getBranchStudents(int id) async {
    final list = await get('/v1/branches/$id/students') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getBranchFinance(int id) async {
    return await get('/v1/branches/$id/finance') as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> getBranchPermissions(int id) async {
    final list = await get('/v1/branches/$id/permissions') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  /// Every key sent here is stored as an override for the branch, so send only changed ones.
  Future<List<Map<String, dynamic>>> updateBranchPermissions(int id, Map<String, bool> changes) async {
    final list = await put('/v1/branches/$id/permissions', body: {
      'permissions': [
        for (final e in changes.entries) {'permission_key': e.key, 'allowed': e.value},
      ],
    }) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> resetBranchPermissions(int id) async {
    final list = await delete('/v1/branches/$id/permissions') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  // ── Approvals ───────────────────────────────────────────────────────────────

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

  // ── Staff ───────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getStaff({int? branchId}) async {
    final list = await get('/v1/staff', query: {'branch_id': branchId}) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getStaffMember(int id) async {
    return await get('/v1/staff/$id') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createStaff(Map<String, dynamic> body) async {
    return await post('/v1/staff', body: body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateStaff(int id, Map<String, dynamic> body) async {
    return await patch('/v1/staff/$id', body: body) as Map<String, dynamic>;
  }

  Future<void> inviteStaff(int id) => post('/v1/staff/$id/invite');

  Future<Map<String, dynamic>> createClass(Map<String, dynamic> body) async {
    return await post('/v1/classes', body: body) as Map<String, dynamic>;
  }

  // ── Students ────────────────────────────────────────────────────────────────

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

  Future<void> inviteStudent(int id) => post('/v1/students/$id/invite');

  Future<Map<String, dynamic>> getStudentsSummary({int? branchId}) async {
    return await get('/v1/students/summary', query: {'branch_id': branchId}) as Map<String, dynamic>;
  }

  // ── Academics, Finance & Reports ────────────────────────────────────────────

  Future<Map<String, dynamic>> getAcademics({int? branchId}) async {
    return await get('/v1/academics', query: {'branch_id': branchId}) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getFinanceSummary({int? branchId}) async {
    return await get('/v1/finance/summary', query: {'branch_id': branchId}) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> exportReport({
    required String reportType,
    required String format,
    int? branchId,
    int? termId,
    String? dateRange,
    bool? includeCharts,
  }) async {
    final normalizedFormat = switch (format.toLowerCase()) {
      'excel' => 'xlsx',
      final other => other,
    };
    return await post('/v1/reports/export', body: {
      'report_type': reportType,
      'format': normalizedFormat,
      if (branchId != null) 'branch_id': branchId,
      if (termId != null) 'term_id': termId,
      if (dateRange != null) 'date_range': dateRange,
      if (includeCharts != null) 'include_charts': includeCharts,
    }) as Map<String, dynamic>;
  }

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

  /// The CSV file itself. It needs the bearer token, so it cannot be a plain link.
  Future<Uint8List> downloadReport(int id) async {
    final response = await _request('GET', '/v1/reports/$id/download');
    _handleResponse(response);
    return response.bodyBytes;
  }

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

  // ── Announcements ───────────────────────────────────────────────────────────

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

  // ── Roles & Permissions ─────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getRolesPermissions() async {
    final list = await get('/v1/roles-permissions') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> updateRolesPermissions(
    List<Map<String, dynamic>> permissions,
  ) async {
    final list = await put('/v1/roles-permissions', body: {'permissions': permissions}) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  // ── Settings ────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAcademicYears() async {
    final list = await get('/v1/settings/academic-years') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createTerm(Map<String, dynamic> body) async {
    return await post('/v1/settings/terms', body: body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTerm(int id, Map<String, dynamic> body) async {
    return await patch('/v1/settings/terms/$id', body: body) as Map<String, dynamic>;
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

  Future<List<Map<String, dynamic>>> getSessions() async {
    final list = await get('/v1/account/sessions') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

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

  // ── Notifications ───────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final list = await get('/v1/notifications') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> markNotificationRead(int id) async {
    await post('/v1/notifications/$id/read');
  }
}

/// Shared formatting helpers for API timestamps and numbers.
String formatCurrency(num amount) {
  final isNegative = amount < 0;
  final rounded = amount.abs().round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < rounded.length; i++) {
    if (i > 0 && (rounded.length - i) % 3 == 0) buf.write(',');
    buf.write(rounded[i]);
  }
  return '${isNegative ? '-' : ''}\$$buf';
}

String formatRelativeTime(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return iso;
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes} m ago';
  if (diff.inDays < 1) return '${diff.inHours} h ago';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 30) return '${diff.inDays} days ago';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
}

String formatShortDate(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return iso;
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
}

String initialsFromName(String? name) {
  final trimmed = (name ?? '').trim();
  if (trimmed.isEmpty) return '?';
  final parts = trimmed.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.length == 1) {
    final w = parts.first;
    return w.substring(0, w.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

String humanizeRole(String? role) {
  return switch (role) {
    'school_director' => 'School Director',
    'branch_manager' => 'Branch Manager',
    'teacher' => 'Teacher',
    'staff' => 'Staff',
    'student' => 'Student',
    final other => other ?? '—',
  };
}

String humanizeStatus(String? status) {
  return switch (status) {
    'on_track' => 'On track',
    'at_risk' => 'At risk',
    'on_leave' => 'On leave',
    'watch' => 'Watch',
    'needs_attention' => 'Needs attention',
    'needs_info' => 'Needs info',
    'pending' => 'Pending',
    'approved' => 'Approved',
    'rejected' => 'Rejected',
    'active' => 'Active',
    'upcoming' => 'Upcoming',
    'completed' => 'Completed',
    'sent' => 'Sent',
    'scheduled' => 'Scheduled',
    'paid' => 'Paid',
    'partial' => 'Partial',
    'unpaid' => 'Unpaid',
    'overdue' => 'Overdue',
    final other => other ?? '—',
  };
}
