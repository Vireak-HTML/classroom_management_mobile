import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Someone new has to open the link in their email before they get an account.
class EmailNotConfirmed extends ApiException {
  const EmailNotConfirmed(String message) : super(403, message);
}

/// The connection to the ClassMaster API and the signed-in person. The router listens to it,
/// so signing in or out moves to the right screens by itself.
class Api extends ChangeNotifier {
  Api._();

  static final Api instance = Api._();

  static const _tokenKey = 'classmaster.token';

  /// Free hosting can need a minute to wake up, so this waits longer than usual.
  static const _timeout = Duration(seconds: 90);

  /// Free hosting sleeps when nobody uses it, and answers 502 for the first seconds of waking up.
  static const _wakingUp = Duration(seconds: 4);

  final _storage = const FlutterSecureStorage();

  /// Replaced in tests.
  http.Client Function() newClient = http.Client.new;

  String? _token;
  Json? user;

  /// Whether the saved session was looked up. The start screen shows until then.
  bool ready = false;

  /// Shown on the sign-in screen after a session ended by itself.
  String? notice;

  /// Who used the app last ("teacher" or "student"), so signing out returns to their sign-in screen.
  String? lastRole;

  bool get signedIn => user != null;

  bool get isTeacher => user?['role'] == 'teacher';

  int? get userId => (user?['id'] as num?)?.toInt();

  /// The start of every signed-in route, "/teacher" or "/student".
  String get home => isTeacher ? '/teacher' : '/student';

  /// API_BASE_URL with or without a trailing slash or "/api".
  static String get baseUrl {
    final url = (dotenv.env['API_BASE_URL']?.trim() ?? 'http://10.0.2.2:8000').replaceFirst(RegExp(r'/+$'), '');
    return url.endsWith('/api') ? '$url/v1' : '$url/api/v1';
  }

  // ── Requests ───────────────────────────────────────────────────────────────

  Uri _uri(String path, [Map<String, Object?>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    final values = {
      for (final e in (query ?? const <String, Object?>{}).entries)
        if (e.value != null && '${e.value}'.isNotEmpty) e.key: '${e.value}',
    };
    return values.isEmpty ? uri : uri.replace(queryParameters: values);
  }

  Future<http.Response> _run(http.BaseRequest request, {String? proof}) async {
    final token = proof ?? _token;
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    final client = newClient();
    final http.Response response;
    try {
      response = await http.Response.fromStream(await client.send(request).timeout(_timeout));
    } finally {
      client.close();
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return response;

    // The server ended the session. An account works on one device at a time, so mostly because of a
    // sign-in on another one, and then the server's message says so.
    if (response.statusCode == 401 && token != null && token == _token) {
      final elsewhere = response.body.contains('"signed_in_elsewhere":true');
      if (elsewhere || user != null) {
        await _forget(elsewhere ? _errorMessage(response) : 'You were signed out. Sign in again to continue.');
      }
    }
    throw ApiException(response.statusCode, _errorMessage(response));
  }

  static String _errorMessage(http.Response response) {
    Object? data;
    try {
      data = jsonDecode(response.body);
    } on FormatException {
      data = null;
    }
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        return '${first is List && first.isNotEmpty ? first.first : first}';
      }
      if (data['message'] case final String message when message.isNotEmpty) return message;
    }
    return switch (response.statusCode) {
      502 || 503 || 504 => "ClassMaster isn't answering. Try again in a minute.",
      _ => 'Something went wrong (${response.statusCode}). Try again.',
    };
  }

  /// [proof] is Firebase's word for who someone is, in place of a session.
  Future<dynamic> send(String method, String path, {Object? body, Map<String, Object?>? query, String? proof}) async {
    // Only requests that change nothing are sent again. Signing in is one of them when it fails.
    final safe = method == 'GET' || const ['/auth/login', '/auth/firebase'].contains(path);
    for (var triesLeft = safe ? 7 : 0;; triesLeft--) {
      final request = http.Request(method, _uri(path, query));
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      try {
        final response = await _run(request, proof: proof);
        return response.body.isEmpty ? null : jsonDecode(response.body);
      } on ApiException catch (e) {
        if (triesLeft == 0 || !const [502, 503, 504].contains(e.statusCode)) rethrow;
      }
      await Future<void>.delayed(_wakingUp);
    }
  }

  Future<dynamic> get(String path, [Map<String, Object?>? query]) => send('GET', path, query: query);

  Future<dynamic> post(String path, [Object? body]) => send('POST', path, body: body);

  Future<dynamic> patch(String path, Object body) => send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => send('DELETE', path);

  /// Sends a file as form data, under the name the endpoint expects.
  Future<dynamic> sendFile(String path, {required String field, required String name, required Uint8List bytes}) async {
    final request = http.MultipartRequest('POST', _uri(path))
      ..files.add(http.MultipartFile.fromBytes(field, bytes, filename: name));
    return jsonDecode((await _run(request)).body);
  }

  Future<Uint8List> download(String path, [Map<String, Object?>? query]) async =>
      (await _run(http.Request('GET', _uri(path, query)))).bodyBytes;

  // ── Session ────────────────────────────────────────────────────────────────

  static bool _usesThisApp(Object? user) => user is Map && const ['teacher', 'student'].contains(user['role']);

  /// Loads the saved session when the app starts. Without a connection this throws, so the
  /// start screen can offer to try again instead of signing the person out.
  Future<void> restore() async {
    try {
      _token = await _storage.read(key: _tokenKey);
    } on Exception {
      _token = null; // for example a backup restored on a new phone, where it can't be decrypted
    }
    if (_token == null) return _setReady();
    try {
      final me = await get('/auth/me');
      if (!_usesThisApp(me)) {
        await _forget();
        return;
      }
      user = me as Json;
      _setReady();
    } on ApiException catch (e) {
      if (e.statusCode != 401) rethrow;
      if (_token != null) await _forget(); // otherwise already done, with a reason
    }
  }

  void _setReady() {
    ready = true;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async =>
      _start(await post('/auth/login', {'email': email, 'password': password, 'device_name': _deviceName}) as Json);

  /// Signs in someone that Firebase knows. Only with [newStudent] this also makes an account.
  Future<void> signInWithProof(String proof, {required bool newStudent}) async {
    final dynamic session;
    try {
      session = await send('POST', '/auth/firebase', proof: proof, body: {'new_student': newStudent, 'device_name': _deviceName});
    } on ApiException catch (e) {
      throw e.statusCode == 403 ? EmailNotConfirmed(e.message) : e;
    }
    await _start(session as Json);
  }

  Future<void> signUp({required String name, required String email, required String password}) async =>
      _start(await post('/auth/register', {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
        'device_name': _deviceName,
      }) as Json);

  static String get _deviceName => switch (defaultTargetPlatform) {
        TargetPlatform.android => 'ClassMaster on Android',
        TargetPlatform.iOS => 'ClassMaster on iPhone',
        _ => 'ClassMaster app',
      };

  static const _usePortal = 'School Directors and Branch Managers use the ClassMaster web portal.';

  Future<void> _start(Json session) async {
    // Only Directors and managers have two-step verification, and this app isn't for them.
    if (session['two_factor_required'] == true) throw const ApiException(403, _usePortal);
    _token = session['token'] as String;
    if (!_usesThisApp(session['user'])) {
      try {
        await post('/auth/logout');
      } on Exception {
        // The unused session expires by itself.
      }
      _token = null;
      throw const ApiException(403, _usePortal);
    }
    await _storage.write(key: _tokenKey, value: _token);
    user = session['user'] as Json;
    notice = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await post('/auth/logout');
    } on Exception {
      // Without a connection the person is still signed out on this phone.
    }
    await _forget();
  }

  Future<void> signOutEverywhere() async {
    await post('/auth/logout-all');
    await _forget();
  }

  Future<void> _forget([String? reason]) async {
    lastRole = user?['role'] as String? ?? lastRole;
    _token = null;
    user = null;
    notice = reason;
    await _storage.delete(key: _tokenKey);
    _setReady();
  }

  /// Stores what an account endpoint returned.
  void updateUser(dynamic changes) {
    user = {...?user, ...(changes as Json)};
    notifyListeners();
  }
}
