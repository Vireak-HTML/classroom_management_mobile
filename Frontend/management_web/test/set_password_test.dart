import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

const _button = 'Set a new password';

Map<String, Object?> _staff(int id, String role) =>
    {'id': id, 'name': 'Dara Sok', 'email': 'dara@school.test', 'role': role, 'branch_id': 1};

void main() {
  testWidgets('the school gives a student a new password', (tester) async {
    final routes = <String, Object?>{
      'GET /students/5': {'id': 5, 'name': 'Ana Chan', 'email': '10422@students.test', 'student_code': '10422', 'branch_id': 1},
      'POST /students/5/password': http.Response(
        jsonEncode({
          'message': 'Your password is incorrect.',
          'errors': {'current_password': ['Your password is incorrect.']},
        }),
        422,
      ),
    };
    await openPortal(
      tester,
      role: 'branch_manager',
      permissions: {'manage_students_enrollment': 'edit'},
      route: '/director/students/5',
      routes: routes,
      body: (requests) async {
        Iterable<http.Request> sent() => requests.where((r) => r.method == 'POST');
        Future<void> save() async {
          await tester.tap(find.text('Save password'));
          await tester.pumpAndSettle();
        }

        await tester.ensureVisible(find.text(_button));
        await tester.tap(find.text(_button));
        await tester.pumpAndSettle();
        expect(find.textContaining('This signs Ana Chan out'), findsOneWidget);
        final fields = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
        await tester.enterText(fields.at(0), 'river stone 42');
        await save();
        expect(find.text('Your own password is required.'), findsOneWidget);
        expect(sent(), isEmpty);

        await tester.enterText(fields.at(1), 'mine');
        await save();
        expect(jsonDecode(sent().single.body), {'password': 'river stone 42', 'current_password': 'mine'});
        expect(find.text('Your password is incorrect.'), findsOneWidget);

        routes['POST /students/5/password'] = <String, Object?>{};
        await save();
        expect(find.byType(Dialog), findsNothing);
        expect(find.text('The new password was saved. Give it to them yourself.'), findsOneWidget);
      },
    );
  });

  for (final (role, permission, id, staffRole, offered) in [
    ('school_director', 'edit', 4, 'branch_manager', true),
    ('school_director', 'edit', 4, 'teacher', true),
    ('branch_manager', 'edit', 4, 'teacher', true),
    ('branch_manager', 'edit', 4, 'branch_manager', false),
    ('branch_manager', 'edit', 1, 'branch_manager', false), // their own account
    ('branch_manager', 'view', 4, 'teacher', false),
  ]) {
    testWidgets('a $role who may $permission staff: $staffRole $id, $offered', (tester) async {
      await openPortal(
        tester,
        role: role,
        permissions: {'manage_teachers_staff': permission},
        route: '/director/staff/$id',
        routes: {'GET /staff/$id': _staff(id, staffRole)},
        body: (_) async {
          expect(find.text('Dara Sok'), findsWidgets);
          expect(find.text(_button), offered ? findsOneWidget : findsNothing);
        },
      );
    });
  }
}
