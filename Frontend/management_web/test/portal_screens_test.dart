import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:management_web/widgets/card.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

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
      route: '/director/branches/3/permissions',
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

  testWidgets('a manager can turn permissions off, but not on', (tester) async {
    Map<String, Object?> permission(String key, bool allowed) =>
        {'permission_key': key, 'label': key, 'allowed': allowed, 'default_allowed': false, 'is_override': true};
    await openPortal(
      tester,
      role: 'branch_manager',
      permissions: {'manage_roles_permissions': 'edit'},
      route: '/director/branches/1/permissions',
      routes: {
        'GET /branches/1': {'id': 1, 'name': 'Kampot'},
        'GET /branches/1/permissions': [permission('view_finance', true), permission('export_reports', false)],
        'PUT /branches/1/permissions': [permission('view_finance', false), permission('export_reports', false)],
      },
      body: (requests) async {
        expect(find.text('Reset to default'), findsNothing);
        await tester.tap(find.text('export_reports'));
        await tester.tap(find.text('view_finance'));
        await tester.pump();
        await tester.tap(find.text('Save permissions'));
        await tester.pumpAndSettle();
        expect(jsonDecode(requests.last.body), {
          'permissions': [
            {'permission_key': 'view_finance', 'allowed': false},
          ],
        });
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

  testWidgets('changing the password sends it and says that it worked', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      route: '/director/settings/security',
      routes: {
        'GET /settings/school': {'security': <String, Object?>{}},
        'GET /account/sessions': <Object>[],
        'POST /account/password': <String, Object?>{},
      },
      body: (requests) async {
        Iterable<http.Request> sent() => requests.where((r) => r.url.path.endsWith('/account/password'));
        Future<void> fillIn(List<String> values) async {
          final fields = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
          for (var i = 0; i < values.length; i++) {
            await tester.enterText(fields.at(i), values[i]);
          }
          await tester.tap(find.text('Update password'));
          await tester.pumpAndSettle();
        }

        await tester.tap(find.text('Change password'));
        await tester.pumpAndSettle();
        await fillIn(['old-secret', 'new-secret-1', 'something-else']);
        expect(find.text('The two passwords are not the same.'), findsOneWidget);
        expect(sent(), isEmpty);

        await fillIn(['old-secret', 'new-secret-1', 'new-secret-1']);
        expect(jsonDecode(sent().single.body), {
          'current_password': 'old-secret',
          'password': 'new-secret-1',
          'password_confirmation': 'new-secret-1',
        });
        expect(find.text('Your password was changed.'), findsOneWidget);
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
            tester.getSize(find.ancestor(of: find.text(text), matching: find.byType(AppCard)).first);
        expect(cardOf('Change password').width, cardOf('Active sessions').width);
      },
    );
  });

  testWidgets('the dashboard does not show 0% before attendance is marked', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/dashboard',
      routes: {
        'GET /director/dashboard': {
          'kpis': {'students': 3, 'teachers': 1, 'attendance_today': null, 'average_grade': null, 'attendance_target': 95},
          'branches': <Object>[],
          'pending_approvals': <Object>[],
          'pending_approvals_count': 0,
        },
      },
      body: (_) async {
        expect(find.text('not marked yet'), findsOneWidget);
        expect(find.text('—'), findsNWidgets(2));
        expect(find.text('0%'), findsNothing);
      },
    );
  });

  testWidgets('an attendance report shows its trend and target', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/reports/9',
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

  testWidgets('a manager only sees the pages their permissions allow', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      route: '/director/staff',
      permissions: {'manage_students_enrollment': 'view'},
      routes: {'GET /branches': <Object>[]},
      body: (requests) async {
        for (final page in ['Staff', 'Finance', 'Dashboard']) {
          expect(find.text(page), findsNothing, reason: page);
        }
        expect(find.text('Students'), findsOneWidget);
        // The staff page itself is not opened either.
        expect(find.text('No branches yet.'), findsOneWidget);
        expect(requests.where((r) => r.url.path.endsWith('/staff')), isEmpty);
      },
    );
  });

  testWidgets('a manager asks for a hire, answers a question, and adds the approved teacher', (tester) async {
    final mine = {..._approval, 'requester': {'id': 1, 'name': 'Test User'}, 'branch_id': 1};
    final routes = <String, Object?>{
      'GET /approvals': <Object>[],
      'POST /approvals': mine,
      'POST /approvals/7/reply': mine,
      'GET /branches': [
        {'id': 1, 'name': 'Siem Reap'},
      ],
      'POST /staff': {'id': 9},
    };
    Map<String, dynamic> sent(List<http.Request> requests, String path) =>
        jsonDecode(requests.lastWhere((r) => r.method == 'POST' && r.url.path.endsWith(path)).body)
            as Map<String, dynamic>;

    await openPortal(
      tester,
      role: 'branch_manager',
      route: '/director/approvals',
      routes: routes,
      body: (requests) async {
        await tester.tap(find.text('New request'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Send request'));
        await tester.pump();
        expect(find.text('Position or subject is required.'), findsOneWidget);
        expect(find.text('Reason is required.'), findsOneWidget);
        final dialog = find.byType(Dialog);
        final fields = find.descendant(of: dialog, matching: find.byType(TextField));
        await tester.enterText(fields.first, 'Physics');
        await tester.enterText(fields.last, 'Nobody teaches it');
        routes['GET /approvals'] = [
          {...mine, 'status': 'needs_info', 'director_note': 'How many hours?'},
        ];
        await tester.tap(find.text('Send request'));
        await tester.pumpAndSettle();
        expect(sent(requests, '/approvals'), {
          'type': 'hire',
          'title': 'New hire: Physics',
          'position_or_subject': 'Physics',
          'reason': 'Nobody teaches it',
          'branch_id': 1,
        });

        await tester.tap(find.text('Reply'));
        await tester.pumpAndSettle();
        await tester.enterText(find.descendant(of: dialog, matching: find.byType(TextField)), '20 a week');
        await tester.pump();
        routes['GET /approvals'] = [
          {...mine, 'status': 'approved', 'position_or_subject': 'Physics'},
        ];
        await tester.tap(find.text('Send reply'));
        await tester.pumpAndSettle();
        expect(sent(requests, '/reply'), {'requester_reply': '20 a week'});

        await tester.tap(find.text('Add teacher'));
        await tester.pumpAndSettle();
        final form = find.byType(TextField).hitTestable();
        await tester.enterText(form.at(1), 'New Teacher');
        await tester.enterText(form.at(2), 'new@school.test');
        await tester.enterText(form.at(3), 'short');
        await tester.tap(find.text('Add staff').last);
        await tester.pumpAndSettle();
        expect(find.text('Use at least 8 characters.'), findsOneWidget);
        await tester.enterText(form.at(3), 'first-password');
        await tester.tap(find.text('Add staff').last);
        await tester.pumpAndSettle();
        final staff = sent(requests, '/staff');
        expect([staff['approval_id'], staff['subject'], staff['branch_id'], staff['email']], [7, 'Physics', 1, 'new@school.test']);
        expect(staff['password'], 'first-password');
        expect(
          find.text('New Teacher can now sign in to the mobile app with new@school.test and the password you chose.'),
          findsOneWidget,
        );
      },
    );
  });

  testWidgets('a manager who may decide still cannot approve their own request', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      route: '/director/approvals',
      permissions: {'approve_reject_requests': 'edit'},
      routes: {
        'GET /approvals': [
          {..._approval, 'requester': {'id': 1, 'name': 'Test User'}},
          {..._approval, 'id': 8, 'title': 'Someone else asked'},
        ],
      },
      body: (_) async {
        expect(find.text('Approve'), findsNothing);
        await tester.tap(find.text('Someone else asked'));
        await tester.pumpAndSettle();
        expect(find.text('Approve'), findsOneWidget);
      },
    );
  });

  testWidgets('a new student can only get a grade level that the branch offers', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/students/add',
      routes: {
        'GET /branches': [
          {'id': 1, 'name': 'Kampot', 'grade_levels': ['Grade 1', 'Grade 2']},
          {'id': 2, 'name': 'Kep', 'grade_levels': null},
        ],
        'GET /settings/school': {'grade_levels': ['Grade 1', 'Grade 2', 'Grade 3']},
      },
      body: (_) async {
        Future<void> choose(int dropdown, String option) async {
          await tester.tap(find.byWidgetPredicate((w) => w is DropdownButton).at(dropdown));
          await tester.pumpAndSettle();
          await tester.tap(find.text(option).last);
          await tester.pumpAndSettle();
        }

        await choose(1, 'Kep'); // no list of its own, so it has every level of the school
        await choose(0, 'Grade 3');
        expect(find.text('Grade 3'), findsOneWidget);
        await choose(1, 'Kampot');
        expect(find.text('Grade 3'), findsNothing);
        await tester.tap(find.byWidgetPredicate((w) => w is DropdownButton).first);
        await tester.pumpAndSettle();
        expect(find.text('Grade 2'), findsWidgets);
        expect(find.text('Grade 3'), findsNothing);
      },
    );
  });

  testWidgets('a new student without an email signs in with the student number and the chosen password', (tester) async {
    await openPortal(
      tester,
      role: 'branch_manager',
      route: '/director/students/add',
      permissions: {'manage_students_enrollment': 'edit'},
      routes: {
        'GET /branches': [
          {'id': 1, 'name': 'Kampot', 'grade_levels': ['Grade 1']},
        ],
        'GET /settings/school': <String, Object?>{},
        'POST /students': {'id': 5, 'student_code': '10422'},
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
        await tester.tap(find.text('Add student').last);
        await tester.pumpAndSettle();
        expect(find.text('Password is required.'), findsOneWidget);
        await tester.enterText(field.at(4), 'first-password');
        await tester.tap(find.text('Add student').last);
        await tester.pumpAndSettle();
        final sent = jsonDecode(requests.singleWhere((r) => r.method == 'POST').body) as Map<String, dynamic>;
        expect([sent['email'], sent['password']], [null, 'first-password']);
        expect(
          find.text('Ana Chan can now sign in to the mobile app with student number 10422 and the password you chose.'),
          findsOneWidget,
        );
      },
    );
  });

  testWidgets('editing someone does not ask for a password', (tester) async {
    await openPortal(tester, role: 'school_director', route: '/director/staff/2/edit', routes: {
      'GET /branches': [
        {'id': 1, 'name': 'Kampot'},
      ],
      'GET /staff/2': {'id': 2, 'name': 'Dara', 'email': 'dara@school.test', 'role': 'teacher', 'branch_id': 1},
    }, body: (_) async {
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.byTooltip('Show password'), findsNothing);
    });
  });

  testWidgets('a new branch offers the grade levels of the school', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/branches/add',
      routes: {
        'GET /settings/school': {'grade_levels': ['Grade 1', 'Grade 2', 'Grade 3']},
        'POST /branches': {'id': 3, 'name': 'Kep'},
      },
      body: (requests) async {
        for (final (i, text) in ['Kep', 'Kep', 'Beach Rd'].indexed) {
          await tester.enterText(find.byType(TextField).hitTestable().at(i + 1), text);
        }
        await tester.tap(find.text('Grade 2'));
        await tester.tap(find.text('Create branch'));
        await tester.pumpAndSettle();
        final sent = requests.singleWhere((r) => r.method == 'POST' && r.url.path.endsWith('/branches'));
        expect((jsonDecode(sent.body) as Map)['grade_levels'], ['Grade 1', 'Grade 3']);
      },
    );
  });

  testWidgets('the Director changes the grade levels in the settings', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/settings',
      routes: {
        'GET /settings/academic-years': <Object>[],
        'GET /settings/school': {'grade_levels': ['Grade 1', 'Grade 2']},
        'PUT /settings/school': <String, Object?>{},
      },
      body: (requests) async {
        final field = find.widgetWithText(TextField, 'Grade 1, Grade 2');
        await tester.enterText(field, ' , ');
        await tester.tap(find.text('Save changes'));
        await tester.pump();
        expect(find.text('Enter at least one grade level.'), findsOneWidget);
        expect(requests.where((r) => r.method == 'PUT'), isEmpty);

        await tester.enterText(find.widgetWithText(TextField, ' , '), 'Grade 1,Grade 2 , Grade 3,Grade 1,');
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        final sent = requests.singleWhere((r) => r.method == 'PUT');
        expect((jsonDecode(sent.body) as Map)['grade_levels'], ['Grade 1', 'Grade 2', 'Grade 3']);
      },
    );
  });

  testWidgets('academics shows the grading scale of the school', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/academics',
      routes: {
        'GET /academics': {
          'average_by_subject': <Object>[],
          'by_branch': <Object>[],
          'grade_distribution': [
            {'grade': 'Pass', 'min': 50, 'max': 100, 'percent': 75},
            {'grade': 'Fail', 'min': 0, 'max': 49, 'percent': 25},
          ],
        },
      },
      body: (_) async {
        expect(find.text('Pass (50 to 100)'), findsOneWidget);
        expect(find.text('75%'), findsOneWidget);
        expect(find.text('Fail (0 to 49)'), findsOneWidget);
        expect(find.textContaining('A ('), findsNothing);
      },
    );
  });

  testWidgets('a long list opens with the first 50 rows', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/staff',
      routes: {
        'GET /branches': <Object>[],
        'GET /staff': [
          for (var i = 0; i < 120; i++) {'id': i, 'name': 'Person $i', 'role': 'teacher'},
        ],
      },
      body: (_) async {
        expect(find.text('Person 49'), findsOneWidget);
        expect(find.text('Person 50'), findsNothing);
        expect(find.text('Showing 50 of 120'), findsOneWidget);
        await tester.ensureVisible(find.text('Show more'));
        await tester.tap(find.text('Show more'));
        await tester.pumpAndSettle();
        expect(find.text('Person 99'), findsOneWidget);
      },
    );
  });
}
