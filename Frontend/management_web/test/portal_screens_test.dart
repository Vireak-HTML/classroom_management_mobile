import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:management_web/main.dart';
import 'package:management_web/screen/director_shell.dart';
import 'package:management_web/services/api_service.dart';
import 'package:material_ui/material_ui.dart';

/// Signs in as [role], opens [route] and runs [body]. [routes] maps "METHOD /path" to the
/// JSON the fake API answers with; anything else is a 500..
Future<void> openPortal(
  WidgetTester tester, {
  required String role,
  required String route,
  required Map<String, Object?> routes,
  Object? arguments,
  required Future<void> Function(List<http.Request> requests) body,
}) async {
  dotenv.loadFromString(envString: 'API_BASE_URL=http://api.test/api');
  tester.view
    ..physicalSize = const Size(1440, 1200)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The test font is much wider than the real one and would overflow at full size.
  tester.platformDispatcher.textScaleFactorTestValue = 0.5;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final requests = <http.Request>[];
  final client = MockClient((request) async {
    requests.add(request);
    final key = '${request.method} ${request.url.path.replaceFirst('/api/v1', '')}';
    if (key == 'POST /auth/login') {
      return http.Response(
        jsonEncode({
          'token': 't',
          'user': {'id': 1, 'name': 'Test User', 'role': role, 'branch_id': 1},
        }),
        200,
      );
    }
    if (!routes.containsKey(key)) return http.Response('{"message":"Server Error"}', 500);
    return http.Response(jsonEncode(routes[key]), 200);
  });

  await http.runWithClient(() async {
    await ApiService.instance.login(email: 'a@b.test', password: 'x');
    await tester.pumpWidget(const ClassMasterWebApp());
    tester.state<NavigatorState>(find.byType(Navigator).first).pushNamed(route, arguments: arguments);
    await tester.pumpAndSettle();
    await body(requests);
  }, () => client);
}

const _approval = {
  'id': 7,
  'type': 'hire',
  'title': 'New teacher: Physics',
  'status': 'pending',
  'branch': {'id': 1, 'name': 'Siem Reap'},
  'requester': {'id': 2, 'name': 'Dara'},
  'reason': 'No teacher',
  'created_at': '2026-11-01T00:00:00Z',
};

void main() {
  testWidgets('director rejects a request with a reason', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/approvals',
      routes: {
        'GET /approvals': [_approval],
        'POST /approvals/7/reject': {..._approval, 'status': 'rejected'},
      },
      body: (requests) async {
        await tester.tap(find.text('Reject'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'Try again in May');
        await tester.tap(find.text('Reject').last);
        await tester.pumpAndSettle();
        final sent = requests.singleWhere((r) => r.url.path.endsWith('/reject'));
        expect(jsonDecode(sent.body), {'director_note': 'Not needed right now: Try again in May'});
      },
    );
  });

  testWidgets('branch manager sees requests but cannot decide on them', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      route: '/director/approvals',
      routes: {
        'GET /approvals': [_approval],
      },
      body: (_) async {
        expect(find.text('Request details'), findsOneWidget);
        expect(find.text('Approve'), findsNothing);
        expect(find.text('Reject'), findsNothing);
      },
    );
  });

  testWidgets('branch permissions send only the switches that changed', (tester) async {
    Map<String, Object?> permission(String key, bool allowed) =>
        {'permission_key': key, 'label': key, 'allowed': allowed, 'default_allowed': allowed, 'is_override': false};
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/branches/permissions',
      arguments: {'id': 3},
      routes: {
        'GET /branches/3': {'id': 3, 'name': 'Kampot'},
        'GET /branches/3/permissions': [permission('view_finance', true), permission('export_reports', false)],
        'PUT /branches/3/permissions': [permission('view_finance', true), permission('export_reports', true)],
      },
      body: (requests) async {
        await tester.tap(find.text('export_reports'));
        await tester.pump();
        await tester.tap(find.text('Save permissions'));
        await tester.pumpAndSettle();
        expect(jsonDecode(requests.last.body), {
          'permissions': [
            {'permission_key': 'export_reports', 'allowed': true},
          ],
        });
        expect(find.text('Permissions saved.'), findsOneWidget);
      },
    );
  });

  testWidgets('a failed load shows the error, and Retry recovers', (tester) async {
    final routes = <String, Object?>{};
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/finance',
      routes: routes,
      body: (_) async {
        expect(find.text('Server Error'), findsOneWidget);
        routes['GET /finance/summary'] = {
          'fees_collected': 1200,
          'outstanding': 0,
          'collection_rate': null,
          'expenses': 0,
          'by_branch': <Object>[],
          'monthly_collected': <Object>[],
        };
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.text('\$1,200'), findsOneWidget);
        expect(find.text('—'), findsOneWidget); // no invoices, so no rate
      },
    );
  });

  testWidgets('security settings for a branch manager hide the school-wide switches', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      route: '/director/settings/security',
      routes: {
        'GET /settings/school': {'security': <String, Object?>{}},
        'GET /account/sessions': [
          {'device': 'Chrome on Windows', 'is_current': true, 'last_active_at': null},
        ],
      },
      body: (_) async {
        expect(find.textContaining('two-step'), findsNothing);
        expect(find.text('Chrome on Windows (this device)'), findsOneWidget);
        // Both cards fill the column, even though the first has little in it.
        Size cardOf(String text) =>
            tester.getSize(find.ancestor(of: find.text(text), matching: find.byType(DirectorCard)).first);
        expect(cardOf('Change password').width, cardOf('Active sessions').width);
      },
    );
  });

  testWidgets('an attendance report shows its trend and target', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/reports/preview',
      arguments: 9,
      routes: {
        'GET /reports/9': {
          'id': 9,
          'type': 'attendance',
          'title': 'Attendance summary',
          'data': {
            'summary': {'average_attendance': 91.5, 'target': 95},
            'trend': [
              {'week_of': '2026-11-30', 'attendance': 88},
              {'week_of': '2026-12-07', 'attendance': 96},
            ],
            'rows': <Object>[],
          },
        },
      },
      body: (_) async {
        expect(find.text('Attendance trend'), findsOneWidget);
        expect(find.textContaining('- - -'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
