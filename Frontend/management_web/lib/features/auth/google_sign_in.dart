import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../core/api/api_service.dart';

/// Asks Google, through Firebase, who someone is. The proof goes to [ApiService.loginWithProof], which makes
/// it a session. Tests replace [instance].
class GoogleSignIn {
  static GoogleSignIn instance = GoogleSignIn();

  Future<FirebaseAuth>? _auth;

  /// Whether the last sign-in is new to Firebase as well.
  bool _isNew = false;

  /// What the Firebase console shows for the web app, as JSON. It is public. Without it, the portal has no
  /// Google sign-in, see RELEASE.md.
  static Map<String, dynamic>? get _settings {
    final text = dotenv.env['FIREBASE_WEB_CONFIG']?.trim() ?? '';
    if (text.isEmpty) return null;
    try {
      return jsonDecode(text) as Map<String, dynamic>;
    } on Object {
      debugPrint('FIREBASE_WEB_CONFIG is not JSON.');
      return null;
    }
  }

  bool get isOn => _settings != null;

  /// Loads Firebase. Done before the click, because a browser only opens Google's window right after it.
  Future<void> prepare() async {
    try {
      await _ready();
    } on Object catch (e) {
      debugPrint('Firebase: $e'); // the click tries again, and says so
    }
  }

  Future<FirebaseAuth> _ready() async {
    try {
      return await (_auth ??= _connect());
    } on Object {
      _auth = null;
      rethrow;
    }
  }

  static Future<FirebaseAuth> _connect() async {
    String of(String name) => _settings![name] as String;
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: of('apiKey'),
        authDomain: of('authDomain'),
        projectId: of('projectId'),
        messagingSenderId: of('messagingSenderId'),
        appId: of('appId'),
      ),
    );
    // Only the session with our server counts, so the browser keeps nothing of Firebase's.
    await FirebaseAuth.instance.setPersistence(Persistence.NONE);
    return FirebaseAuth.instance;
  }

  /// Null when the person closed Google's window.
  Future<String?> ask() async {
    try {
      final auth = await _ready();
      final answer = await auth.signInWithPopup(GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}));
      _isNew = answer.additionalUserInfo?.isNewUser ?? false;
      return await answer.user!.getIdToken();
    } on FirebaseException catch (e) {
      debugPrint('Firebase: ${e.code}');
      if (const ['popup-closed-by-user', 'cancelled-popup-request', 'user-cancelled'].contains(e.code)) return null;
      throw ApiException(400, explain(e.code));
    }
  }

  /// Called once the server has answered. When the school doesn't know them, Firebase shouldn't either:
  /// the school couldn't add this address any more.
  Future<void> forget({bool unknown = false}) async {
    try {
      final auth = await _ready();
      if (unknown && _isNew) await auth.currentUser?.delete();
      await auth.signOut();
    } on Object catch (e) {
      debugPrint('Firebase: $e');
    }
  }

  @visibleForTesting
  static String explain(String code) => switch (code) {
        'popup-blocked' => 'Your browser blocked Google’s window. Allow pop-ups for this page and try again.',
        'network-request-failed' ||
        'script-load-failed' =>
          'Can’t reach Google. Check your connection and try again, or use your password.',
        'too-many-requests' => 'Too many tries. Wait a few minutes and try again.',
        'user-disabled' => 'This account is turned off. Ask your School Director.',
        _ => 'Signing in with Google didn’t work. Try again, or use your password.',
      };
}
