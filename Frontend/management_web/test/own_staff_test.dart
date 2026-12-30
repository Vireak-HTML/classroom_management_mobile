import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

const _branch = {'id': 3, 'name': 'Siem Reap'};
const _routes = <String, Object?>{
  'GET /branches': [_branch],
  'GET /staff': <Object>[],
  'POST /staff': {'id': 9},
};

/// The dropdowns of the form: the branch, then the role.
List<DropdownButton<Object?>> _choices(WidgetTester tester) =>
    tester.widgetList<DropdownButton<Object?>>(find.byWidgetPredicate((w) => w is DropdownButton)).toList();

void main() {
  testWidgets('a manager adds a teacher or staff to their own branch', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      profile: {'branch_id': 3, 'branch': _branch},
      permissions: {'manage_teachers_staff': 'edit', 'hire_new_teachers': 'edit'},
      route: '/director/staff',
      routes: _routes,
      body: (requests) async {
        await tester.tap(find.text('Add staff'));
        await tester.pumpAndSettle();
        final [branch, role] = _choices(tester);
        expect([branch.value, branch.onChanged], [3, null], reason: 'their own branch, which stays');
        expect(role.items!.map((i) => i.value), ['teacher', 'staff']);

        final form = find.byType(TextField).hitTestable(); // the first one is the search
        await tester.enterText(form.at(1), 'New Teacher');
        await tester.enterText(form.at(2), 'new@school.test');
        await tester.enterText(form.at(3), 'first-password');
        await tester.tap(find.widgetWithText(FilledButton, 'Add staff').hitTestable());
        await tester.pumpAndSettle();
        final sent = jsonDecode(requests.lastWhere((r) => r.method == 'POST').body) as Map<String, dynamic>;
        expect([sent['branch_id'], sent['role']], [3, 'teacher']);
      },
    );
  });

  testWidgets('the Director chooses the branch and can add a manager', (tester) async {
    await openPortal(tester, role: 'school_director', route: '/director/staff/add', routes: {
      ..._routes,
      'GET /branches': [_branch, {'id': 4, 'name': 'Kampot'}],
    }, body: (_) async {
      final [branch, role] = _choices(tester);
      expect([branch.value, branch.onChanged == null], [null, false]);
      expect(role.items!.map((i) => i.value), ['teacher', 'branch_manager', 'staff']);
    });
  });

  testWidgets('a manager cannot change their own role', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      permissions: {'manage_teachers_staff': 'edit'},
      route: '/director/staff/1/edit',
      routes: {
        ..._routes,
        'GET /staff/1': {'id': 1, 'name': 'Test User', 'email': 'me@school.test', 'role': 'branch_manager', 'branch_id': 3},
      },
      body: (_) async {
        final [branch, role] = _choices(tester);
        expect([branch.onChanged, role.value, role.onChanged], [null, 'branch_manager', null]);
      },
    );
  });
}
