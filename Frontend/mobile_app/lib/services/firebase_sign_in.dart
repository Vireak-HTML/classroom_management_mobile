import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api.dart';

/// Asks Firebase who someone is, by email and password or with Google. Its proof goes to
/// [Api.signInWithProof], which makes it a session. Tests replace [instance].
class FirebaseSignIn {
  /// Tests of this class itself give it another [auth] and [google].
  FirebaseSignIn({Future<FirebaseAuth> Function()? auth, GoogleSignIn? google})
      : _auth = auth ?? _connect,
        _google = google ?? GoogleSignIn.instance;

  static FirebaseSignIn instance = FirebaseSignIn();

  static const _wrong = 'Invalid email or password.';

  final Future<FirebaseAuth> Function() _auth;
  final GoogleSignIn _google;

  /// Google's part may only be prepared once.
  bool _googleReady = false;

  /// The uid that a Google sign-in just made at Firebase, until [forget] has dealt with it.
  String? _newcomer;

  static Future<FirebaseAuth> _connect() async {
    await Firebase.initializeApp();
    return FirebaseAuth.instance;
  }

  /// Only once the server knows Firebase too, see RELEASE.md. The iPhone isn't set up for it yet, and
  /// signs in through the server as before.
  bool get isOn =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android && dotenv.env['FIREBASE_SIGN_IN']?.trim() == 'true';

  Future<String> withPassword(String email, String password) => _ask((auth) async {
        await auth.signInWithEmailAndPassword(email: email, password: password);
        return _proof(auth);
      });

  /// Null when the person closed Google's window.
  Future<String?> withGoogle() => _ask((auth) async {
        try {
          if (!_googleReady) await _google.initialize();
          _googleReady = true;
          final account = await _google.authenticate();
          final answer = await auth.signInWithCredential(GoogleAuthProvider.credential(idToken: account.authentication.idToken));
          if (answer.additionalUserInfo?.isNewUser ?? false) _newcomer = answer.user?.uid;
        } on GoogleSignInException catch (e) {
          if (e.code == GoogleSignInExceptionCode.canceled) {
            debugPrint('Google: ${e.description}'); // Android also says this when the app isn't registered at Google
            return null;
          }
          rethrow;
        }
        return _proof(auth);
      });

  /// Makes the sign-in and sends the email to confirm the address. The account follows after that.
  Future<void> signUp({required String name, required String email, required String password}) => _ask((auth) async {
        await auth.createUserWithEmailAndPassword(email: email, password: password);
        await auth.currentUser!.updateDisplayName(name);
        await auth.currentUser!.sendEmailVerification();
      });

  Future<void> sendConfirmation() => _ask((auth) async => auth.currentUser!.sendEmailVerification());

  /// Null while the address isn't confirmed.
  Future<String?> confirmed() => _ask((auth) async {
        await auth.currentUser!.reload();
        // Only a new proof says that the address is confirmed.
        return auth.currentUser!.emailVerified ? _proof(auth, renew: true) : null;
      });

  /// From here on the session with the server counts. It also lets the person choose another Google account.
  /// When someone [unknown] to the school was new to Firebase too, they are deleted there: the school couldn't
  /// add their address any more.
  Future<void> forget({bool unknown = false}) async {
    await _try(() => _ask((auth) async {
          final person = auth.currentUser;
          if (unknown && person != null && person.uid == _newcomer) await person.delete();
          _newcomer = null; // not when deleting failed, so that their next try can still do it
        }));
    await _try(() => _ask((auth) => auth.signOut()));
    if (_googleReady) await _try(_google.signOut);
  }

  /// Tidying up never stops a sign-in.
  Future<void> _try(Future<void> Function() step) async {
    try {
      await step();
    } on Object catch (e) {
      debugPrint('Firebase: $e');
    }
  }

  Future<String> _proof(FirebaseAuth auth, {bool renew = false}) async => (await auth.currentUser!.getIdToken(renew))!;

  Future<T> _ask<T>(Future<T> Function(FirebaseAuth auth) question) async {
    try {
      return await question(await _auth());
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase: ${e.code}');
      throw ApiException(400, explain(e.code));
    }
  }

  /// Doesn't say whether an address has an account.
  @visibleForTesting
  static String explain(String code) => switch (code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' || 'user-disabled' || 'invalid-email' => _wrong,
        'email-already-in-use' => "That didn't work with this email. If you signed up before, sign in instead.",
        'weak-password' || 'password-does-not-meet-requirements' => 'Choose a longer password, with letters and numbers.',
        'too-many-requests' => 'Too many tries. Wait a few minutes and try again.',
        'network-request-failed' => "Can't reach the sign-in service. Check your internet connection and try again.",
        _ => "Signing in didn't work. Try again.",
      };
}
