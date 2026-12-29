import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

/// Firebase emails people the school adds a link to confirm their address.
void main() {
  testWidgets('adding a student says that an email was sent', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/students/add',
      routes: {
        'GET /branches': [
          {'id': 1, 'name': 'Kampot', 'grade_levels': ['Grade 1']},
        ],
        'GET /settings/school': <String, Object?>{},
        'POST /students': {'id': 5, 'student_code': '10422', 'invited_at': '2026-12-29T04:00:00Z'},
        'GET /students': <Object>[],
        'GET /students/summary': <String, Object?>{},
      },
      body: (requests) async {
        final field = find.byType(TextField).hitTestable();
        await tester.enterText(field.at(1), 'Ana');
        await tester.enterText(field.at(2), 'Chan');
        await tester.tap(find.byWidgetPredicate((w) => w is DropdownButton).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Grade 1').last);
        await tester.pumpAndSettle();
        await tester.enterText(field.at(3), 'ana@example.test');
        await tester.enterText(field.at(4), 'first-password');
        await tester.tap(find.text('Add student').last);
        await tester.pumpAndSettle();
        expect(find.textContaining('with ana@example.test and the password you chose. We also emailed a link'), findsOneWidget);
        expect(find.textContaining('spam folder'), findsOneWidget);
      },
    );
  });

  for (final (role, invitedAt, usedAt, button) in [
    ('teacher', null, null, 'Send invite'), // the first email failed
    ('teacher', '2026-12-29T04:00:00Z', null, 'Send invite again'),
    ('teacher', '2026-12-29T04:00:00Z', '2026-12-29T05:00:00Z', null),
    ('staff', null, null, null), // can't sign in anywhere yet
  ]) {
    testWidgets('$role, invited $invitedAt, signed in $usedAt: ${button ?? 'no button'}', (tester) async {
      await openPortal(
        tester,
        role: 'school_director',
        route: '/director/staff/5',
        routes: {
          'GET /staff/5': {'id': 5, 'name': 'Ms. Lim', 'email': 'lim@example.test', 'role': role, 'invited_at': invitedAt, 'email_verified_at': usedAt},
          'POST /staff/5/invite': {'message': 'Invite sent.'},
        },
        body: (requests) async {
          expect(find.textContaining('Send invite'), button == null ? findsNothing : findsOneWidget);
          if (button == null) return;
          await tester.ensureVisible(find.text(button));
          await tester.tap(find.text(button));
          await tester.pumpAndSettle();
          expect(requests.where((r) => r.method == 'POST' && r.url.path.endsWith('/staff/5/invite')), hasLength(1));
          expect(find.textContaining('spam folder'), findsOneWidget);
        },
      );
    });
  }
}
