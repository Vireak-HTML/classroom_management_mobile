import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:management_web/core/api/api_service.dart';
import 'package:management_web/core/browser/browser_stub.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

const _me = {
  'name': 'Dara Sok',
  'email': 'dara@school.test',
  'phone': '012 345 678',
  'avatar_url': null,
  'branch': {'id': 1, 'name': 'Siem Reap'},
  'permissions': {'manage_teachers_staff': 'edit'},
};

Finder _field(String label) => find.descendant(
      of: find.ancestor(of: find.text(label, findRichText: true), matching: find.byType(Column)).first,
      matching: find.byType(TextField),
    );

void main() {
  for (final role in ['school_director', 'branch_manager']) {
    final me = {'id': 1, 'role': role, ..._me};
    Map<String, dynamic> sent(List<http.Request> requests) => jsonDecode(requests.last.body) as Map<String, dynamic>;

    testWidgets('a $role opens their profile from the menu and changes it', (tester) async {
      final routes = <String, Object?>{'GET /auth/me': me, 'GET /settings/school': <String, Object?>{}};
      await openPortal(tester, role: role, profile: _me, route: '/director/settings/grading', routes: routes, body: (requests) async {
        await tester.tap(find.byTooltip('Your account'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View your profile'));
        await tester.pumpAndSettle();
        expect(find.text('My profile'), findsOneWidget);
        expect(find.text('dara@school.test'), findsOneWidget);
        expect(find.text('012 345 678'), findsOneWidget);

        // The answer has no permissions, which must not take them away here.
        routes['PATCH /account/profile'] = {...me, 'name': 'Dara Chan', 'phone': null}..remove('permissions');
        await tester.enterText(_field('Full name *'), 'Dara Chan');
        await tester.enterText(_field('Phone'), '');
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        expect(sent(requests), {'name': 'Dara Chan', 'phone': null});
        expect(find.text('Profile saved.'), findsOneWidget);
        expect(find.text('Dara Chan'), findsNWidgets(2), reason: 'the field and the top bar');
        expect(ApiService.instance.can('manage_teachers_staff'), isTrue);
      });
    });

    testWidgets('a $role needs their password for another email', (tester) async {
      final routes = <String, Object?>{'GET /auth/me': me, 'PATCH /account/profile': {...me, 'email': 'new@school.test'}};
      await openPortal(tester, role: role, profile: _me, route: '/director/profile', routes: routes, body: (requests) async {
        expect(find.byTooltip('Show password'), findsNothing);
        await tester.enterText(_field('Email *'), 'new@school.test');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        expect(find.text('Your password, to change your email is required.'), findsOneWidget);
        expect(requests.where((r) => r.method == 'PATCH'), isEmpty);

        await tester.enterText(_field('Your password, to change your email *'), 'river-lamp-81');
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        expect(sent(requests), {
          'name': 'Dara Sok',
          'phone': '012 345 678',
          'email': 'new@school.test',
          'current_password': 'river-lamp-81',
        });
        expect(find.byTooltip('Show password'), findsNothing);
      });
    });
  }

  testWidgets('a photo is uploaded, shown and removed', (tester) async {
    addTearDown(() => photoToPick = null);
    final me = {'id': 1, 'role': 'school_director', ..._me};
    const address = 'https://files.test/me.jpg';
    final shown = find.byWidgetPredicate(
      (w) => w is Image && w.image is NetworkImage && (w.image as NetworkImage).url == address,
    );
    await openPortal(tester, role: 'school_director', profile: _me, route: '/director/profile', routes: {
      'GET /auth/me': me,
      'POST /account/avatar': {...me, 'avatar_url': address},
      'DELETE /account/avatar': me,
    }, body: (requests) async {
      final before = requests.length;
      await tester.tap(find.text('Add a photo'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(before), reason: 'no file was chosen');

      photoToPick = Uint8List.fromList(utf8.encode('a small picture'));
      await tester.tap(find.text('Add a photo'));
      await tester.pumpAndSettle();
      expect(requests.last.headers['content-type'], startsWith('multipart/form-data'));
      expect(requests.last.headers['Authorization'], 'Bearer t');
      expect(requests.last.body, allOf(contains('name="photo"; filename="photo.jpg"'), contains('a small picture')));
      expect(shown, findsNWidgets(2), reason: 'the page and the top bar');

      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      expect(shown, findsNothing);
      expect(find.text('Add a photo'), findsOneWidget);
    });
  });
}
