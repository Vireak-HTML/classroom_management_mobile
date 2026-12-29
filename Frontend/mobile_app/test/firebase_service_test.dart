import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mobile_app/services/api.dart';
import 'package:mobile_app/services/firebase_sign_in.dart';

/// The real [FirebaseSignIn], with only Google's packages replaced.
void main() {
  late _Auth auth;
  late _Google google;
  late FirebaseSignIn signIn;

  setUp(() {
    auth = _Auth();
    google = _Google();
    signIn = FirebaseSignIn(auth: () async => auth, google: google);
  });

  Matcher says(String text) => throwsA(isA<ApiException>().having((e) => e.message, 'message', contains(text)));

  test('the right password gives a proof', () async {
    expect(await signIn.withPassword('dara@example.test', 'river-lamp-81'), 'proof 1');
    expect(auth.calls, ['password dara@example.test river-lamp-81']);
  });

  test('a refusal by Firebase becomes a message for the person', () async {
    auth.refusal = 'invalid-credential';
    await expectLater(signIn.withPassword('dara@example.test', 'wrong'), says('Invalid email or password.'));
    auth.refusal = 'network-request-failed';
    await expectLater(signIn.withPassword('dara@example.test', 'river-lamp-81'), says('internet connection'));
    auth.refusal = 'email-already-in-use';
    await expectLater(signIn.signUp(name: 'Dara', email: 'dara@example.test', password: 'river-lamp-81'), says('sign in instead'));
  });

  test("Google's word goes to Firebase, and Google is prepared only once", () async {
    expect(await signIn.withGoogle(), 'proof 1');
    expect(auth.calls, ['google id-token']);
    await signIn.forget();
    expect(await signIn.withGoogle(), isNotNull);
    expect(google.calls, ['initialize', 'authenticate', 'sign out', 'authenticate']);
  });

  test("closing Google's window gives no proof and no mistake", () async {
    google.failure = GoogleSignInExceptionCode.canceled;
    expect(await signIn.withGoogle(), isNull);
    expect(auth.calls, isEmpty);
  });

  test('another problem at Google is not hidden', () async {
    google.failure = GoogleSignInExceptionCode.clientConfigurationError;
    await expectLater(signIn.withGoogle(), throwsA(isA<GoogleSignInException>()));
    expect(auth.calls, isEmpty);
  });

  test('Google can be tried again when preparing it failed', () async {
    google.isBroken = true;
    await expectLater(signIn.withGoogle(), throwsA(isA<StateError>()));
    google.isBroken = false;
    expect(await signIn.withGoogle(), 'proof 1');
  });

  test('signing up sends the email, and only a confirmed address gives a new proof', () async {
    await signIn.signUp(name: 'Dara Sok', email: 'dara@example.test', password: 'river-lamp-81');
    expect(auth.calls, ['create dara@example.test river-lamp-81', 'name Dara Sok', 'send email']);
    expect(await signIn.confirmed(), isNull);

    await signIn.sendConfirmation();
    expect(auth.calls.last, 'send email');
    auth.linkOpened = true;
    expect(await signIn.confirmed(), 'proof 2'); // the first one still says that it isn't confirmed
  });

  test('forgetting signs out of both, and never stops a sign-in', () async {
    await signIn.withPassword('dara@example.test', 'river-lamp-81');
    await signIn.forget();
    expect(auth.currentUser, isNull);
    expect(google.calls, isEmpty); // it wasn't used

    auth.refusal = 'internal-error';
    await signIn.forget();
  });

  group('someone the school does not know', () {
    test('is deleted at Firebase when Google just made them there', () async {
      auth.isNew = true;
      await signIn.withGoogle();
      await signIn.forget(unknown: true);
      expect(auth.calls, ['google id-token', 'delete']);
      expect(auth.currentUser, isNull);
      expect(google.calls.last, 'sign out');
    });

    test('stays when Firebase knew them already', () async {
      await signIn.withGoogle();
      await signIn.forget(unknown: true);
      await signIn.withPassword('dara@example.test', 'river-lamp-81');
      await signIn.forget(unknown: true);
      expect(auth.calls, isNot(contains('delete')));
      expect(auth.currentUser, isNull);
    });

    test('is still signed out when deleting fails, and deleted after the next try', () async {
      auth
        ..isNew = true
        ..cannotDelete = true;
      await signIn.withGoogle();
      await signIn.forget(unknown: true);
      expect(auth.currentUser, isNull);
      expect(google.calls.last, 'sign out');

      auth
        ..isNew = false // Firebase has them by now
        ..cannotDelete = false;
      await signIn.withGoogle();
      await signIn.forget(unknown: true);
      expect(auth.calls.last, 'delete');
    });

    test('is never mixed up with someone else, or with a student who got an account', () async {
      auth
        ..isNew = true
        ..cannotDelete = true;
      await signIn.withGoogle();
      await signIn.forget(unknown: true);
      auth
        ..isNew = false
        ..cannotDelete = false
        ..uid = 'someone else';
      await signIn.withPassword('sophea@example.test', 'river-lamp-81');
      await signIn.forget(unknown: true);
      expect(auth.calls, isNot(contains('delete')));

      auth.isNew = true;
      await signIn.withGoogle();
      await signIn.forget(); // the server made their account
      auth.isNew = false;
      await signIn.withGoogle();
      await signIn.forget(unknown: true);
      expect(auth.calls, isNot(contains('delete')));
    });
  });
}

/// Like Firebase, it only notices an opened link after a reload, and keeps its proof until a new one is asked for.
class _Auth implements FirebaseAuth {
  final calls = <String>[];

  /// Firebase's code for why it says no.
  String? refusal;
  bool linkOpened = false;
  bool isNew = false;
  bool cannotDelete = false;
  String uid = 'dara';
  bool _knowsLink = false;
  int _proof = 1;

  @override
  User? currentUser;

  Future<UserCredential> _enter(String call) async {
    if (refusal != null) throw FirebaseAuthException(code: refusal!);
    calls.add(call);
    currentUser = _User(this, emailVerified: _knowsLink);
    return _Credential(currentUser!, isNew: isNew);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({required String email, required String password}) =>
      _enter('password $email $password');

  @override
  Future<UserCredential> createUserWithEmailAndPassword({required String email, required String password}) =>
      _enter('create $email $password');

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) =>
      _enter('google ${(credential as OAuthCredential).idToken}');

  @override
  Future<void> signOut() async {
    if (refusal != null) throw FirebaseAuthException(code: refusal!);
    currentUser = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _User implements User {
  _User(this._auth, {required this.emailVerified});

  final _Auth _auth;

  @override
  final bool emailVerified;

  @override
  late final String uid = _auth.uid;

  @override
  Future<void> delete() async {
    if (_auth.cannotDelete) throw FirebaseAuthException(code: 'network-request-failed');
    _auth.calls.add('delete');
    _auth.currentUser = null;
  }

  @override
  Future<void> updateDisplayName(String? displayName) async => _auth.calls.add('name $displayName');

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? actionCodeSettings]) async => _auth.calls.add('send email');

  @override
  Future<void> reload() async {
    _auth._knowsLink = _auth.linkOpened;
    _auth.currentUser = _User(_auth, emailVerified: _auth._knowsLink);
  }

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => 'proof ${forceRefresh ? ++_auth._proof : _auth._proof}';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Credential implements UserCredential {
  _Credential(this.user, {required bool isNew}) : additionalUserInfo = AdditionalUserInfo(isNewUser: isNew);

  @override
  final User user;

  @override
  final AdditionalUserInfo additionalUserInfo;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Google implements GoogleSignIn {
  final calls = <String>[];
  GoogleSignInExceptionCode? failure;
  bool isBroken = false;

  @override
  Future<void> initialize({String? clientId, String? serverClientId, String? nonce, String? hostedDomain}) async {
    if (isBroken) throw StateError('not ready');
    calls.add('initialize');
  }

  @override
  Future<GoogleSignInAccount> authenticate({List<String> scopeHint = const []}) async {
    if (failure != null) throw GoogleSignInException(code: failure!);
    calls.add('authenticate');
    return _Account();
  }

  @override
  Future<void> signOut() async => calls.add('sign out');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Account implements GoogleSignInAccount {
  @override
  GoogleSignInAuthentication get authentication => const GoogleSignInAuthentication(idToken: 'id-token');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
