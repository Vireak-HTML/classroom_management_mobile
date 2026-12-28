import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

const _button = 'Delete account';

Map<String, Object?> _person(int id, String name, {String role = 'teacher', int branch = 1, int classes = 0}) => {
      'id': id,
      'name': name,
      'role': role,
      'branch_id': branch,
      'teaching_classes': [for (var i = 1; i <= classes; i++) {'id': i, 'name': 'Class $i', 'students_count': 20}],
    };

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.tap(what);
  await tester.pumpAndSettle();
}

Iterable<http.Request> _deletes(List<http.Request> requests) => requests.where((r) => r.method == 'DELETE');

void main() {
  testWidgets('the Director deletes someone without classes', (tester) async {
    final routes = <String, Object?>{
      'GET /staff/4': _person(4, 'Dara Sok', role: 'branch_manager'),
      'GET /staff': [_person(5, 'Ana Chan')],
      'GET /branches': <Object>[],
      'DELETE /staff/4': {'message': 'Staff member removed.'},
    };
    await openPortal(tester, role: 'school_director', route: '/director/staff/4', routes: routes, body: (requests) async {
      await _tap(tester, find.text(_button));
      expect(find.textContaining('Dara Sok can no longer sign in'), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is DropdownButton), findsNothing);
      await _tap(tester, find.text('Cancel'));
      expect(_deletes(requests), isEmpty);

      await _tap(tester, find.text(_button));
      await _tap(tester, find.text(_button).last);
      expect(_deletes(requests).single.url.query, isEmpty);
      expect(find.text('The account of Dara Sok was deleted.'), findsOneWidget);
      expect(find.text('All staff'), findsOneWidget);
      expect(find.text('Ana Chan'), findsOneWidget);
    });
  });

  testWidgets('a colleague of the same branch takes over the classes', (tester) async {
    final routes = <String, Object?>{
      'GET /staff/4': _person(4, 'Dara Sok', classes: 2),
      'GET /staff': [
        _person(4, 'Dara Sok'),
        _person(5, 'Ana Chan'),
        _person(6, 'Bopha Lim', role: 'staff'),
        _person(7, 'Chan Vuth', branch: 2),
      ],
      'GET /branches': <Object>[],
      'DELETE /staff/4': http.Response(jsonEncode({'message': 'Choose another teacher of the same branch.'}), 422),
    };
    await openPortal(tester, role: 'school_director', route: '/director/staff/4', routes: routes, body: (requests) async {
      Future<void> delete({bool choose = true}) async {
        await _tap(tester, find.text(_button));
        if (choose) {
          await _tap(tester, find.byWidgetPredicate((w) => w is DropdownButton));
          for (final other in ['Bopha Lim', 'Chan Vuth']) {
            expect(find.text(other), findsNothing);
          }
          await _tap(tester, find.text('Ana Chan').last);
        }
        await _tap(tester, find.text(_button).last);
      }

      await delete(choose: false);
      expect(find.text('New teacher for 2 classes is required.'), findsOneWidget);
      expect(_deletes(requests), isEmpty);
      await _tap(tester, find.text('Cancel'));

      await delete();
      expect(_deletes(requests).single.url.query, 'new_teacher_id=5');
      expect(find.text('Choose another teacher of the same branch.'), findsOneWidget);
      expect(find.text('Leave history'), findsOneWidget); // still on the profile

      routes['DELETE /staff/4'] = <String, Object?>{};
      await delete();
      expect(find.text('The account of Dara Sok was deleted.'), findsOneWidget);
      expect(find.text('All staff'), findsOneWidget);
    });
  });

  testWidgets('a manager does not get the button', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      permissions: {'manage_teachers_staff': 'edit'},
      route: '/director/staff/4',
      routes: {'GET /staff/4': _person(4, 'Dara Sok')},
      body: (_) async {
        expect(find.text('Edit profile'), findsOneWidget);
        expect(find.text(_button), findsNothing);
      },
    );
  });
}
