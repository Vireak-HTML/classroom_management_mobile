import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_app/services/firebase_sign_in.dart';

import 'support.dart';

/// Firebase says who someone is, and the server makes that a session.
void main() {
  const call = 'POST /auth/firebase';
  const dara = {'id': 3, 'name': 'Dara Sok', 'email': 'dara@example.test', 'role': 'student'};

  Map<String, Object?> answers(Object? answer) => {
        call: answer,
        for (final path in ['classes', 'announcements', 'assignments']) 'GET /$path': <Object>[],
      };

  http.Response refused(int status, String message) => http.Response('{"message":"$message"}', status);

  Future<void> open(WidgetTester tester, String role) async {
    await tapText(tester, 'Continue as $role');
    await tapText(tester, 'Sign in');
  }

  testWidgets('a student continues with Google', (tester) async {
    final firebase = FakeFirebase();
    final api = await startApp(tester, answers: answers({'token': 'new', 'user': dara}), firebase: firebase);
    await open(tester, 'student');
    await tapText(tester, 'Continue with Google');
    expect(find.text('No classes yet'), findsOneWidget);
    expect(api.bodyOf(call), containsPair('new_student', true));
    expect(api.authorization[call], 'Bearer google-proof');
    expect(api.authorization['GET /classes'], 'Bearer new'); // from here on our own session
    expect(await const FlutterSecureStorage().read(key: 'classmaster.token'), 'new');
    expect(firebase.calls, ['google', 'forget']);
    expect(api.unknown, isEmpty);
  });

  testWidgets('a student sees the terms before Google makes an account', (tester) async {
    await startApp(tester, answers: answers(500), firebase: FakeFirebase());
    await open(tester, 'student');
    expect(find.text('By continuing with Google you agree to the'), findsOneWidget);
    await tapText(tester, 'Terms and Privacy Policy');
    expect(find.text('Continue with Google'), findsNothing); // the terms are open
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets("closing Google's window is not a mistake", (tester) async {
    final api = await startApp(tester, answers: answers(500), firebase: FakeFirebase(google: null));
    await open(tester, 'student');
    await tapText(tester, 'Continue with Google');
    expect(api.called(call), isFalse);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.textContaining('went wrong'), findsNothing);
  });

  testWidgets('a teacher the school does not know gets no account', (tester) async {
    final firebase = FakeFirebase();
    final api = await startApp(tester, answers: answers(refused(404, 'There is no account with this email address.')), firebase: firebase);
    await open(tester, 'teacher');
    expect(find.text('Terms and Privacy Policy'), findsNothing); // Google makes no account here
    await tapText(tester, 'Continue with Google');
    expect(api.bodyOf(call), containsPair('new_student', false));
    expect(find.text('There is no account with this email address.'), findsOneWidget);
    expect(firebase.calls.last, 'forget unknown'); // so they can choose another account, and the school can add this one
  });

  testWidgets('after a failed try only the teacher page takes a newcomer out of Firebase', (tester) async {
    for (final (role, call) in [('teacher', 'forget unknown'), ('student', 'forget')]) {
      final firebase = FakeFirebase();
      await startApp(tester, answers: answers(500), firebase: firebase);
      await open(tester, role);
      await tapText(tester, 'Continue with Google');
      expect(firebase.calls, ['google', call], reason: role); // the student's account may have been made
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('an email goes to Firebase and a student number to the server', (tester) async {
    final firebase = FakeFirebase();
    final api = await startApp(tester, answers: {...answers({'token': 'new', 'user': dara}), 'POST /auth/login': 401}, firebase: firebase);
    await open(tester, 'student');
    await tester.enterText(field('Email or student number'), '10422');
    await tester.enterText(field('Password'), 'wrong');
    await tapText(tester, 'Sign in');
    expect(api.bodyOf('POST /auth/login'), containsPair('email', '10422'));
    expect(firebase.calls, isEmpty);

    await tester.enterText(field('Email or student number'), 'dara@example.test');
    await tapText(tester, 'Sign in');
    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(api.called(call), isFalse);

    await tester.enterText(field('Password'), FakeFirebase.password);
    await tapText(tester, 'Sign in');
    expect(api.authorization[call], 'Bearer password-proof');
    expect(find.text('No classes yet'), findsOneWidget);
  });

  testWidgets('a new student confirms the address and gets in when the app comes back', (tester) async {
    final firebase = FakeFirebase();
    final api = await startApp(tester, answers: answers({'token': 'new', 'user': dara}), firebase: firebase);
    await tapText(tester, 'Continue as student');
    await tapText(tester, 'Create account');
    await tester.enterText(field('Full name'), 'Dara Sok');
    await tester.enterText(field('Email address'), 'dara@example.test');
    await tester.enterText(field('Password'), FakeFirebase.password);
    await tester.enterText(field('Confirm password'), FakeFirebase.password);
    await tapText(tester, 'Create account');
    expect(firebase.calls, ['sign up Dara Sok dara@example.test']);
    expect(find.text('Confirm your email'), findsOneWidget);
    expect(find.textContaining('dara@example.test'), findsOneWidget);

    await tapText(tester, 'Send the email again');
    expect(find.text('We sent another email.'), findsOneWidget);
    await tapText(tester, 'I opened the link');
    expect(find.textContaining('Not confirmed yet'), findsOneWidget);
    expect(api.called(call), isFalse);

    firebase.isConfirmed = true;
    for (final state in ['inactive', 'hidden', 'paused', 'hidden', 'inactive', 'resumed']) {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage('flutter/lifecycle', const StringCodec().encodeMessage('AppLifecycleState.$state'), (_) {});
    }
    await tester.pumpAndSettle();
    expect(api.authorization[call], 'Bearer confirmed-proof');
    expect(find.text('No classes yet'), findsOneWidget);
    expect(api.unknown, isEmpty);
  });

  testWidgets('someone who did not confirm yet can do that after signing in, or use another address', (tester) async {
    final firebase = FakeFirebase();
    await startApp(tester, answers: answers(refused(403, 'Confirm your email address first.')), firebase: firebase);
    await open(tester, 'student');
    await tester.enterText(field('Email or student number'), 'dara@example.test');
    await tester.enterText(field('Password'), FakeFirebase.password);
    await tapText(tester, 'Sign in');
    expect(find.text('Confirm your email'), findsOneWidget);
    expect(firebase.calls, isNot(contains('forget'))); // still needed to send the email again
    await tapText(tester, 'Use another email');
    expect(find.text('Welcome back'), findsOneWidget);
    expect(firebase.calls.last, 'forget');
  });

  testWidgets('a manager with Google is sent to the web portal', (tester) async {
    final firebase = FakeFirebase();
    await startApp(tester, answers: answers({'two_factor_required': true, 'challenge': 'c'}), firebase: firebase);
    await open(tester, 'teacher');
    await tapText(tester, 'Continue with Google');
    expect(find.textContaining('web portal'), findsOneWidget);
    expect(firebase.calls.last, startsWith('forget'));
    expect(await const FlutterSecureStorage().read(key: 'classmaster.token'), isNull);
  });

  testWidgets('a password can also be chosen by email, for someone who only used Google', (tester) async {
    final api = await startApp(tester, user: dara, answers: {...answers(null), 'POST /auth/forgot-password': {}}, firebase: FakeFirebase());
    await tapText(tester, 'Account');
    await tapText(tester, 'Settings');
    await tapText(tester, 'Change password');
    await tapText(tester, 'No password yet, or forgot it?');
    expect(api.bodyOf('POST /auth/forgot-password'), {'email': 'dara@example.test'});
    expect(find.textContaining('We sent a link to dara@example.test'), findsOneWidget);
  });

  testWidgets('while it is off nothing about Firebase shows', (tester) async {
    final api = await startApp(tester, answers: {'POST /auth/login': 401});
    await open(tester, 'student');
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Terms and Privacy Policy'), findsNothing);
    await tester.enterText(field('Email or student number'), 'dara@example.test');
    await tester.enterText(field('Password'), 'secret123');
    await tapText(tester, 'Sign in');
    expect(api.called('POST /auth/login'), isTrue);
  });

  test('it is only on when the build says so, and on Android', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final (platform, setting, on) in [
      (TargetPlatform.android, 'true', true),
      (TargetPlatform.android, 'false', false),
      (TargetPlatform.iOS, 'true', false),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      dotenv.loadFromString(envString: 'FIREBASE_SIGN_IN=$setting');
      expect(FirebaseSignIn().isOn, on, reason: '$platform $setting');
    }
    dotenv.loadFromString(envString: 'API_BASE_URL=x');
    expect(FirebaseSignIn().isOn, isFalse);
  });

  test('a refusal does not say whether the address has an account', () {
    expect({for (final code in ['wrong-password', 'user-not-found', 'invalid-credential', 'user-disabled']) FirebaseSignIn.explain(code)}, hasLength(1));
  });
}
