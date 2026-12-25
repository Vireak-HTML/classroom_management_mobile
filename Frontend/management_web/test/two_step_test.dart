import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:management_web/core/api/api_service.dart';
import 'package:management_web/core/browser/browser.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

const _challenge = {'two_factor_required': true, 'challenge': 'c1'};
const _manager = {'id': 4, 'name': 'Dara Sok', 'role': 'branch_manager', 'branch_id': 1};
const _codes = {
  'backup_codes': ['aaaaa-bbbbb', 'ccccc-ddddd'],
};

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'dara@example.com');
  await tester.enterText(find.byType(TextField).last, 'secret');
  await _tap(tester, 'Sign in');
}

void main() {
  testWidgets('signing in asks for the code, and only then keeps a session', (tester) async {
    final routes = <String, Object?>{
      'POST /auth/login': _challenge,
      'POST /auth/two-factor': 422,
      'GET /branches': <Object>[],
    };
    await openPortal(tester, route: '/signin', routes: routes, body: (requests) async {
      await _signIn(tester);
      expect(find.text('Enter your code'), findsOneWidget);
      expect(readToken(), isNull);

      await tester.enterText(find.byType(TextField), '111 111');
      await _tap(tester, 'Continue');
      expect(find.text('Enter your code'), findsOneWidget); // a wrong code can be tried again

      routes['POST /auth/two-factor'] = {'token': 't', 'user': _manager};
      await tester.enterText(find.byType(TextField), '222 222');
      await _tap(tester, 'Continue');
      // The same browser each time, so the server ends the sessions on other devices only.
      final device = jsonDecode(requests[0].body)['device_id'];
      expect(device, hasLength(32));
      expect(jsonDecode(requests[2].body), {'challenge': 'c1', 'code': '222 222', 'device_id': device});
      expect(readToken(), 't');
      expect(find.text('No branches yet.'), findsOneWidget);
    });
  });

  testWidgets('a code that comes too late goes back to the password', (tester) async {
    await openPortal(
      tester,
      route: '/signin',
      routes: {'POST /auth/login': _challenge, 'POST /auth/two-factor': 401},
      body: (_) async {
        await _signIn(tester);
        await tester.enterText(find.byType(TextField), '111111');
        await _tap(tester, 'Continue');
        expect(find.text('Welcome back'), findsOneWidget);
      },
    );
  });

  testWidgets('a manager whose school requires it sets it up before anything else', (tester) async {
    await openPortal(
      tester,
      route: '/signin',
      routes: {
        'POST /auth/login': {
          'token': 't',
          'user': {..._manager, 'two_factor_setup_required': true},
        },
        'POST /account/two-factor': {'secret': 'ABCDEFGH', 'url': 'otpauth://totp/x'},
        'POST /account/two-factor/confirm': _codes,
        'GET /branches': <Object>[],
      },
      body: (requests) async {
        await _signIn(tester);
        expect(find.textContaining('Your school requires'), findsOneWidget);
        expect(find.text('Not now'), findsNothing);

        await tester.enterText(find.byType(TextField), 'secret');
        await _tap(tester, 'Continue');
        expect(find.text('ABCD EFGH'), findsOneWidget);
        await tester.enterText(find.byType(TextField), '123456');
        await _tap(tester, 'Turn on');
        expect(find.textContaining('aaaaa-bbbbb'), findsOneWidget);
        expect(requests.where((r) => r.method == 'GET'), isEmpty); // nothing else was loaded yet

        await _tap(tester, 'I have saved them');
        expect(find.text('No branches yet.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('a requirement made during a session opens the setup', (tester) async {
    writeToken('saved');
    await openPortal(
      tester,
      route: '/director/branches',
      routes: {
        'GET /auth/me': _manager,
        'GET /branches': http.Response('{"message":"Set it up.","two_factor_setup_required":true}', 403),
        'POST /auth/logout': <String, Object?>{},
      },
      body: (_) async {
        expect(find.textContaining('Your school requires'), findsOneWidget);
        await _tap(tester, 'Sign out');
        expect(find.text('Welcome back'), findsOneWidget);
        expect(ApiService.instance.isAuthenticated, isFalse);
      },
    );
  });

  testWidgets('a director turns it on, renews the backup codes and requires it for managers', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/settings/security',
      routes: {
        'GET /settings/school': {'security': <String, Object?>{}},
        'PUT /settings/school': {'security': <String, Object?>{}},
        'GET /account/sessions': <Object>[],
        'POST /account/two-factor': {'secret': 'ABCDEFGH', 'url': 'otpauth://totp/x'},
        'POST /account/two-factor/confirm': _codes,
        'POST /account/two-factor/backup-codes': _codes,
        'POST /account/two-factor/turn-off': <String, Object?>{},
      },
      body: (requests) async {
        http.Request sent(String path) => requests.lastWhere((r) => r.url.path.endsWith(path) && r.method != 'GET');

        await _tap(tester, 'Require two-step verification for Branch Managers');
        await _tap(tester, 'Save changes');
        expect(jsonDecode(sent('/settings/school').body)['security'], containsPair('require_two_factor_for_branch_managers', true));

        expect(find.text('Two-step verification: off'), findsOneWidget);
        await _tap(tester, 'Turn on');
        await tester.enterText(find.byType(TextField), 'secret');
        await _tap(tester, 'Continue');
        await tester.enterText(find.byType(TextField), '123456');
        await _tap(tester, 'Turn on');
        await _tap(tester, 'I have saved them');
        expect(find.text('Two-step verification: on'), findsOneWidget);

        await _tap(tester, 'New backup codes');
        await tester.enterText(find.byType(TextField).last, '654321');
        await tester.pump();
        await _tap(tester, 'Continue');
        expect(jsonDecode(sent('/backup-codes').body), {'code': '654321'});
        expect(find.textContaining('ccccc-ddddd'), findsOneWidget);
        await _tap(tester, 'I have saved them');

        await _tap(tester, 'Turn off');
        await tester.enterText(find.byType(TextField).last, '777777');
        await tester.pump();
        await _tap(tester, 'Turn off');
        expect(jsonDecode(sent('/turn-off').body), {'code': '777777'});
        expect(find.text('Two-step verification: off'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('a director resets a manager who lost the phone', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/staff/4',
      routes: {
        'GET /staff/4': {..._manager, 'email': 'dara@example.com', 'two_factor_enabled': true},
        'DELETE /staff/4/two-factor': <String, Object?>{},
      },
      body: (requests) async {
        await _tap(tester, 'Reset two-step verification');
        expect(find.textContaining('speaking to Dara Sok'), findsOneWidget);
        await _tap(tester, 'Reset');
        expect(requests.any((r) => r.method == 'DELETE' && r.url.path.endsWith('/staff/4/two-factor')), isTrue);
      },
    );
  });
}
