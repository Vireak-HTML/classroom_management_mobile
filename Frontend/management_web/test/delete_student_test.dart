import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'open_portal.dart';

const _button = 'Delete student';

Map<String, Object?> _student(int id, String name) => {'id': id, 'name': name, 'role': 'student', 'branch_id': 1};

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.tap(what);
  await tester.pumpAndSettle();
}

Iterable<http.Request> _deletes(List<http.Request> requests) => requests.where((r) => r.method == 'DELETE');

void main() {
  testWidgets('the Director deletes a student after a warning', (tester) async {
    final routes = <String, Object?>{
      'GET /students/7': _student(7, 'Dara Sok'),
      'GET /students': [_student(8, 'Ana Chan')],
      'GET /students/summary': {'enrolled': 1, 'new_this_term': 0, 'attendance_concerns': 0, 'average_grade': null},
      'GET /branches': <Object>[],
      'GET /settings/school': <String, Object?>{},
      'DELETE /students/7': http.Response(
        jsonEncode({'message': 'This student has invoices, so they cannot be removed.'}),
        422,
      ),
    };
    await openPortal(tester, role: 'school_director', route: '/director/students/7', routes: routes, body: (requests) async {
      await _tap(tester, find.text(_button));
      expect(find.textContaining('Dara Sok can no longer sign in'), findsOneWidget);
      expect(find.textContaining('messages and files are deleted too'), findsOneWidget);
      await _tap(tester, find.text('Cancel'));
      expect(_deletes(requests), isEmpty);

      await _tap(tester, find.text(_button));
      await _tap(tester, find.text(_button).last);
      expect(_deletes(requests), hasLength(1));
      expect(find.text('This student has invoices, so they cannot be removed.'), findsOneWidget);
      expect(find.text('Mobile app account'), findsOneWidget); // still on the student's page

      routes['DELETE /students/7'] = {'message': 'Student removed.'};
      await _tap(tester, find.text(_button));
      await _tap(tester, find.text(_button).last);
      expect(find.text('The account of Dara Sok was deleted.'), findsOneWidget);
      expect(find.text('Mobile app account'), findsNothing);
      expect(find.text('Ana Chan'), findsOneWidget);
    });
  });

  testWidgets('a manager does not get the button', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      permissions: {'manage_students_enrollment': 'edit'},
      route: '/director/students/7',
      routes: {'GET /students/7': _student(7, 'Dara Sok')},
      body: (_) async {
        expect(find.text('Edit student'), findsOneWidget);
        expect(find.text(_button), findsNothing);
      },
    );
  });
}
