import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support.dart';

void main() {

  testWidgets('a student signs in with a student number and signs out again', (tester) async {
    final api = await startApp(tester, answers: {
      'POST /auth/login': {'token': 'new', 'user': student},
      'GET /classes': <Object>[],
      'GET /announcements': <Object>[],
      'GET /assignments': <Object>[],
      'GET /notifications': <Object>[],
    });
    await tapText(tester, 'Continue as student');
    await tapText(tester, 'Sign in');
    await tapText(tester, 'Sign in');
    expect(find.textContaining('Enter your email or student number'), findsOneWidget);
    expect(api.called('POST /auth/login'), isFalse);

    await tester.enterText(field('Email or student number'), ' 10422 ');
    await tester.enterText(field('Password'), 'secret123');
    await tapText(tester, 'Sign in');
    expect(api.bodyOf('POST /auth/login'), containsPair('email', '10422'));
    expect(find.text('My Classes'), findsOneWidget);
    expect(await const FlutterSecureStorage().read(key: 'classmaster.token'), 'new');

    await tapText(tester, 'Account');
    expect(find.textContaining('invalid'), findsNothing); // the stand-in email
    await tapText(tester, 'Sign out');
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(await const FlutterSecureStorage().read(key: 'classmaster.token'), isNull);
    expect(api.unknown, isEmpty);
  });

  testWidgets('a sleeping server is given time to wake up', (tester) async {
    var tries = 0;
    final api = await startApp(tester, answers: {
      'POST /auth/login': (_) => ++tries < 3 ? 502 : {'token': 'new', 'user': student},
      for (final path in ['classes', 'announcements', 'assignments']) 'GET /$path': <Object>[],
    });
    await tapText(tester, 'Continue as student');
    await tapText(tester, 'Sign in');
    await tester.enterText(field('Email or student number'), '10422');
    await tester.enterText(field('Password'), 'secret123');
    await tapText(tester, 'Sign in');
    expect(find.text('My Classes'), findsOneWidget);
    expect(tries, 3);
    expect(api.unknown, isEmpty);
  });

  testWidgets('a manager is sent to the web portal and no session is kept', (tester) async {
    final api = await startApp(tester, answers: {
      'POST /auth/login': {'token': 'new', 'user': {'id': 9, 'name': 'Boss', 'role': 'branch_manager'}},
    });
    await tapText(tester, 'Continue as teacher');
    expect(find.text('Create account'), findsNothing); // teachers get theirs from the school
    await tapText(tester, 'Sign in');
    await tester.enterText(field('Email address'), 'boss@school.edu');
    await tester.enterText(field('Password'), 'secret123');
    await tapText(tester, 'Sign in');
    expect(find.textContaining('web portal'), findsOneWidget);
    expect(api.called('POST /auth/logout'), isTrue);
    expect(await const FlutterSecureStorage().read(key: 'classmaster.token'), isNull);
  });

  testWidgets('someone with two-step verification is sent to the web portal', (tester) async {
    await startApp(tester, answers: {
      'POST /auth/login': {'two_factor_required': true, 'challenge': 'c'},
    });
    await tapText(tester, 'Continue as teacher');
    await tapText(tester, 'Sign in');
    await tester.enterText(field('Email address'), 'boss@school.edu');
    await tester.enterText(field('Password'), 'secret123');
    await tapText(tester, 'Sign in');
    expect(find.textContaining('web portal'), findsOneWidget);
    expect(await const FlutterSecureStorage().read(key: 'classmaster.token'), isNull);
  });

  testWidgets('a student creates an account', (tester) async {
    final api = await startApp(tester, answers: {
      'POST /auth/register': {'token': 'new', 'user': student},
      'GET /classes': <Object>[],
      'GET /announcements': <Object>[],
    });
    await tapText(tester, 'Continue as student');
    await tapText(tester, 'Create account');
    await tester.enterText(field('Full name'), 'Avery Anderson');
    await tester.enterText(field('Email address'), 'avery@school.edu');
    await tester.enterText(field('Password'), 'secret123');
    await tester.enterText(field('Confirm password'), 'different');
    await tapText(tester, 'Create account');
    expect(find.textContaining("don't match"), findsOneWidget);
    await tester.enterText(field('Confirm password'), 'secret123');
    await tapText(tester, 'Create account');
    expect(api.bodyOf('POST /auth/register'), containsPair('password_confirmation', 'secret123'));
    expect(find.text('No classes yet'), findsOneWidget);
  });

  testWidgets('a forgotten password sends a link', (tester) async {
    final api = await startApp(tester, answers: {'POST /auth/forgot-password': {'message': 'ok'}});
    await tapText(tester, 'Continue as teacher');
    await tapText(tester, 'Sign in');
    await tapText(tester, 'Forgot password?');
    await tester.enterText(field('Email address'), 'frizzle@school.edu');
    await tapText(tester, 'Send link');
    expect(api.bodyOf('POST /auth/forgot-password'), {'email': 'frizzle@school.edu'});
    expect(find.text('Check your email'), findsOneWidget);
  });

  testWidgets('without a connection the saved session is kept and can be tried again', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {'GET /classes': <Object>[]});
    // Start again, this time offline.
    api.offline = true;
    final offline = await startApp(tester, user: teacher, answers: {'GET /classes': <Object>[], 'GET /auth/me': 500});
    expect(find.text('Try again'), findsOneWidget);
    offline.answers['GET /auth/me'] = teacher;
    await tapText(tester, 'Try again');
    expect(find.text('No classes yet'), findsOneWidget);
  });

  testWidgets('a session that ended elsewhere goes back to sign-in with a reason', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {'GET /classes': [biology], 'GET /classes/7/overview': 401});
    await tapText(tester, biology['name']! as String);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.textContaining('You were signed out'), findsOneWidget);
    expect(api.unknown, isEmpty);
  });

  testWidgets('a sign-in on another device is explained, also after a restart', (tester) async {
    final elsewhere = http.Response('{"message":"Your account was used to sign in on another device.","signed_in_elsewhere":true}', 401);
    await startApp(tester, user: teacher, answers: {'GET /classes': [biology], 'GET /classes/7/overview': elsewhere});
    await tapText(tester, biology['name']! as String);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Your account was used to sign in on another device.'), findsOneWidget);

    await startApp(tester, user: teacher, answers: {'GET /auth/me': elsewhere});
    await tapText(tester, 'Continue as teacher');
    await tapText(tester, 'Sign in');
    expect(find.text('Your account was used to sign in on another device.'), findsOneWidget);
    expect(await const FlutterSecureStorage().read(key: 'classmaster.token'), isNull);
  });
}
