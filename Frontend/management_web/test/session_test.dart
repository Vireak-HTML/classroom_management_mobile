import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:management_web/core/api/api_service.dart';
import 'package:management_web/core/browser/browser.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

const _manager = {
  'id': 4,
  'name': 'Dara Sok',
  'role': 'branch_manager',
  'branch_id': 1,
  'branch': {'id': 1, 'name': 'Kampot'},
};

void main() {
  testWidgets('an invited student chooses a password on a phone and is sent to the mobile app', (tester) async {
    await openPortal(
      tester,
      route: '/reset-password?token=abc&email=cm-1%40students.classmaster.invalid&invite=1',
      size: const Size(380, 700),
      routes: {
        'POST /auth/reset-password': {'role': 'student', 'sign_in': 'CM-2026-0001'},
      },
      body: (requests) async {
        expect(find.text('Welcome to ClassMaster'), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'my-password');
        await tester.enterText(find.byType(TextField).last, 'my-passwor');
        await tester.tap(find.text('Save password'));
        await tester.pump();
        expect(find.text('The two passwords are not the same.'), findsOneWidget);
        expect(requests, isEmpty);

        await tester.enterText(find.byType(TextField).last, 'my-password');
        await tester.tap(find.text('Save password'));
        await tester.pumpAndSettle();
        expect(jsonDecode(requests.single.body), {
          'token': 'abc',
          'email': 'cm-1@students.classmaster.invalid',
          'password': 'my-password',
          'password_confirmation': 'my-password',
          'invite': true,
        });
        expect(find.textContaining('CM-2026-0001'), findsOneWidget);
        expect(find.text('Sign in'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('refreshing a page keeps the session and the open record', (tester) async {
    writeToken('saved');
    await openPortal(
      tester,
      route: '/director/students/5',
      routes: {
        'GET /auth/me': {..._manager, 'permissions': {'manage_students_enrollment': 'view'}},
        'GET /students/5': {'id': 5, 'name': 'Ana Chan', 'grade_level': 'Grade 7'},
      },
      body: (requests) async {
        expect(requests.first.headers['Authorization'], 'Bearer saved');
        expect(find.text('Ana Chan'), findsWidgets);
        expect(find.text('Edit student'), findsNothing); // read-only access
      },
    );
  });

  testWidgets('a session that ended while away goes to the sign-in page', (tester) async {
    writeToken('old');
    await openPortal(
      tester,
      route: '/director/finance',
      routes: {'GET /auth/me': 401},
      body: (_) async {
        expect(find.text('Welcome back'), findsOneWidget);
        expect(readToken(), isNull);
      },
    );
  });

  testWidgets('a server that does not answer does not sign anyone out', (tester) async {
    writeToken('saved');
    final routes = <String, Object?>{};
    await openPortal(
      tester,
      route: '/director/branches',
      routes: routes,
      body: (_) async {
        expect(find.text('Server Error'), findsOneWidget);
        routes['GET /auth/me'] = _manager;
        routes['GET /branches'] = <Object>[];
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.text('No branches yet.'), findsOneWidget);
      },
    );
  });

  testWidgets('protected pages need a sign-in', (tester) async {
    await openPortal(tester, route: '/director/staff', routes: {}, body: (requests) async {
      expect(find.text('Welcome back'), findsOneWidget);
      expect(requests, isEmpty);
    });
  });

  testWidgets('a session ended by the server returns to sign-in with a reason', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/finance',
      routes: {'GET /finance/summary': 401},
      body: (_) async {
        expect(find.textContaining('You were signed out.'), findsOneWidget);
        expect(ApiService.instance.isAuthenticated, isFalse);
      },
    );
  });

  testWidgets('a sign-in on another device is explained, also after a refresh', (tester) async {
    final elsewhere = http.Response(
      '{"message":"Your account was used to sign in on another device.","signed_in_elsewhere":true}',
      401,
    );
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/finance',
      routes: {'GET /finance/summary': elsewhere},
      body: (_) async {
        expect(find.text('Your account was used to sign in on another device.'), findsOneWidget);
        // Signing in again clears it.
        await ApiService.instance.login(email: 'a@b.test', password: 'x');
        expect(ApiService.instance.endedReason, isNull);
        ApiService.instance.endSession();
      },
    );

    await tester.pumpWidget(const SizedBox());
    writeToken('old');
    await openPortal(
      tester,
      route: '/director/finance',
      routes: {'GET /auth/me': elsewhere},
      body: (_) async {
        expect(find.text('Welcome back'), findsOneWidget);
        expect(find.text('Your account was used to sign in on another device.'), findsOneWidget);
      },
    );
    ApiService.instance.endedReason = null;
  });

  testWidgets('idle people are signed out, busy people are not', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/branches',
      autoSignOutMinutes: 30,
      routes: {
        'GET /branches': <Object>[],
        'GET /auth/me': {'id': 1, 'role': 'school_director', 'auto_sign_out_minutes': 30},
        'POST /auth/logout': <String, Object?>{},
      },
      body: (requests) async {
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(minutes: 12));
          await tester.tapAt(const Offset(700, 900));
        }
        await tester.pump(const Duration(seconds: 30));
        expect(find.text('No branches yet.'), findsOneWidget);
        // Typing for a long time would otherwise look idle to the server.
        expect(requests.where((r) => r.url.path.endsWith('/auth/me')), isNotEmpty);

        await tester.pump(const Duration(minutes: 31));
        await tester.pumpAndSettle();
        expect(find.textContaining('after 30 minutes without activity'), findsOneWidget);
        expect(requests.last.url.path, endsWith('/auth/logout'));
      },
    );
  });
}
