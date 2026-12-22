import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:management_web/main.dart';
import 'package:management_web/services/api_service.dart';
import 'package:management_web/services/browser.dart';
import 'package:material_ui/material_ui.dart';

import 'portal_screens_test.dart' show openPortal;

/// Opens the app at [address], the way a link in an email or a page refresh does.
Future<void> openAddress(
  WidgetTester tester,
  String address, {
  required Map<String, Object?> routes,
  Size size = const Size(1440, 1200),
  required Future<void> Function(List<http.Request> requests) body,
}) async {
  dotenv.loadFromString(envString: 'API_BASE_URL=http://api.test/api');
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = 0.5;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(ApiService.instance.endSession);

  final requests = <http.Request>[];
  await http.runWithClient(() async {
    ApiService.instance.readSavedSession();
    await tester.pumpWidget(ClassMasterWebApp(initialRoute: address));
    await tester.pumpAndSettle();
    await body(requests);
  }, () => MockClient((request) async {
        requests.add(request);
        final answer = routes['${request.method} ${request.url.path.replaceFirst('/api/v1', '')}'];
        if (answer is int) return http.Response('{"message":"Unauthenticated."}', answer);
        if (answer is http.Response) return answer;
        return http.Response(jsonEncode(answer ?? {'message': 'Server Error'}), answer == null ? 500 : 200);
      }));
}

const _manager = {
  'id': 4,
  'name': 'Dara Sok',
  'role': 'branch_manager',
  'branch_id': 1,
  'branch': {'id': 1, 'name': 'Kampot'},
};

void main() {
  testWidgets('an invited student chooses a password on a phone and is sent to the mobile app', (tester) async {
    await openAddress(
      tester,
      '/reset-password?token=abc&email=cm-1%40students.classmaster.invalid&invite=1',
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
    await openAddress(
      tester,
      '/director/students/detail?id=5',
      routes: {
        'GET /auth/me': {..._manager, 'permissions': {'manage_students_enrollment': 'view'}},
        'GET /students/5': {'id': 5, 'name': 'Ana Chan', 'grade_level': 'Grade 7'},
      },
      body: (requests) async {
        expect(requests.first.headers['Authorization'], 'Bearer saved');
        expect(find.text('Ana Chan'), findsOneWidget);
        expect(find.text('Edit student'), findsNothing); // read-only access
      },
    );
  });

  testWidgets('a session that ended while away goes to the sign-in page', (tester) async {
    writeToken('old');
    await openAddress(
      tester,
      '/director/finance',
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
    await openAddress(
      tester,
      '/director/branches',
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
    await openAddress(tester, '/director/staff', routes: {}, body: (requests) async {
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
