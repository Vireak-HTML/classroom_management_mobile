import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../browser/browser.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

/// The connection to the API: requests, the session and what the signed-in person may do.
/// Each feature adds its own calls in an `x_api.dart` file.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  String? _token;
  Map<String, dynamic>? currentUser;
  final ValueNotifier<int> pendingApprovalsCount = ValueNotifier<int>(0);

  /// Requests that are waiting for an answer.
  final ValueNotifier<int> activeRequests = ValueNotifier<int>(0);

  /// Goes up with every saved change, so a page knows when what it shows may be out of date.
  int changes = 0;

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

  /// Goes up when the signed-in person changes their name or photo, so the top bar shows it.
  final ValueNotifier<int> profileChanges = ValueNotifier<int>(0);

  /// Keeps what the API said about the signed-in person after they changed something about themselves.
  void updateUser(dynamic data) {
    currentUser = {...?currentUser, ...data as Map<String, dynamic>};
    profileChanges.value++;
  }

  bool get isDirector => (currentUser?['role'] as String?) == 'school_director';

  String get userName {
    final name = (currentUser?['name'] as String?)?.trim();
    if (name != null && name.isNotEmpty) return name;
    return roleLabel;
  }

  /// The address of their photo, or null when they have none.
  String? get userPhoto => currentUser?['avatar_url'] as String?;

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
      String message = switch (response.statusCode) {
        502 || 503 || 504 => 'The server isn’t answering. Try again in a minute.',
        _ => 'Something went wrong (${response.statusCode}). Try again.',
      };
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

  /// It also refuses the first requests while it wakes up. A browser hides that answer from the
  /// portal, so it looks the same as having no connection.
  static const _wakingUp = Duration(seconds: 4);

  Future<http.Response> _request(String method, String path, {Map<String, dynamic>? query, Object? body, String? proof, http.MultipartFile? file}) async {
    // Only requests that change nothing are sent again. Signing in is one of them when it fails.
    var triesLeft = method == 'GET' || path == '/v1/auth/login' || proof != null ? 7 : 0;
    activeRequests.value++;
    try {
      while (true) {
        final uri = _uri(path, query);
        final request = file == null ? http.Request(method, uri) : (http.MultipartRequest(method, uri)..files.add(file));
        request.headers.addAll(_headers); // a file replaces the content type with its own
        if (request is http.Request && body != null) request.body = jsonEncode(body);
        if (proof != null) request.headers['Authorization'] = 'Bearer $proof';
        final client = http.Client();
        try {
          final response = await http.Response.fromStream(await client.send(request).timeout(_timeout));
          if (triesLeft == 0 || !const [502, 503, 504].contains(response.statusCode)) return response;
        } on http.ClientException {
          if (triesLeft == 0) rethrow;
        } finally {
          client.close();
        }
        triesLeft--;
        await Future<void>.delayed(_wakingUp);
      }
    } finally {
      activeRequests.value--;
    }
  }

  Future<dynamic> _send(String method, String path, {Map<String, dynamic>? query, Object? body, String? proof, http.MultipartFile? file}) async {
    final token = _token;
    final response = await _request(method, path, query: query, body: body, proof: proof, file: file);
    // The session ended on the server: a sign-in on another device, or idle for too long.
    if (response.statusCode == 401 && token != null && token == _token && !path.startsWith('/v1/auth/log')) {
      endSession();
      if (response.body.contains('"signed_in_elsewhere":true')) {
        endedReason = (jsonDecode(response.body) as Map<String, dynamic>)['message'] as String?;
      }
      onSessionEnded?.call();
    }
    // The Director has just made two-step verification a requirement.
    if (response.statusCode == 403 && !mustSetUpTwoStep && response.body.contains('"two_factor_setup_required":true')) {
      currentUser = {...?currentUser, 'two_factor_setup_required': true};
      onTwoStepRequired?.call();
    }
    final data = _handleResponse(response);
    if (method != 'GET') changes++;
    return data;
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) => _send('GET', path, query: query);

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) => _send('POST', path, body: body);

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) => _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) => _send('PATCH', path, body: body);

  Future<dynamic> delete(String path, {Map<String, dynamic>? query}) => _send('DELETE', path, query: query);

  Future<dynamic> sendFile(String path, {required String field, required String name, required Uint8List bytes}) =>
      _send('POST', path, file: http.MultipartFile.fromBytes(field, bytes, filename: name));

  /// A file. It needs the bearer token, so it cannot be a plain link.
  Future<Uint8List> getBytes(String path) async {
    final response = await _request('GET', path);
    _handleResponse(response);
    return response.bodyBytes;
  }

  // ── Auth & Account ──────────────────────────────────────────────────────────

  /// Returns null once signed in. With two-step verification it returns a challenge, which
  /// [loginWithCode] needs together with the code.
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    return _continueSignIn(await post('/v1/auth/login', body: {
      'email': email,
      'password': password,
      'device_id': _deviceId,
    }));
  }

  /// The same with Firebase's [proof] of who someone is, after a Google sign-in.
  Future<String?> loginWithProof(String proof) async =>
      _continueSignIn(await _send('POST', '/v1/auth/firebase', proof: proof, body: {'device_id': _deviceId}));

  Future<String?> _continueSignIn(dynamic answer) async {
    final data = answer as Map<String, dynamic>;
    if (data['two_factor_required'] == true) return data['challenge'] as String;
    await _startSession(data);
    return null;
  }

  Future<void> loginWithCode({required String challenge, required String code}) async {
    final data = await post('/v1/auth/two-factor', body: {'challenge': challenge, 'code': code, 'device_id': _deviceId});
    await _startSession(data as Map<String, dynamic>);
  }

  /// Tells this browser apart from other devices: an account works on one device at a time, but in
  /// as many tabs as someone likes. It is random and says nothing about the person.
  static String get _deviceId {
    final saved = readPreference('device');
    if (saved != null) return saved;
    final random = Random.secure();
    final id = [for (var i = 0; i < 16; i++) random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
    writePreference('device', id);
    return id;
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
    endedReason = null;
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

  /// What the sign-in page says after a sign-in on another device ended this session.
  String? endedReason;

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

  // Two-step verification

  bool get mustSetUpTwoStep => currentUser?['two_factor_setup_required'] == true;
  bool get isTwoStepOn => currentUser?['two_factor_enabled'] == true;
  bool get isTwoStepMandatory => currentUser?['two_factor_mandatory'] == true;
}
