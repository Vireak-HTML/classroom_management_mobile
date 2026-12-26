import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:management_web/core/format.dart';
import 'package:management_web/widgets/fields.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

const _branches = [
  {'id': 1, 'name': 'Kampot'},
  {'id': 2, 'name': 'Kep'},
];

Map<String, Object?> _invoice(int id, String student, {num paid = 0, String due = '2099-01-31', List<Object> payments = const []}) => {
      'id': id,
      'student': {'id': id, 'name': student},
      'branch': _branches.first,
      'title': 'Term 1 fees',
      'amount': 120.5,
      'paid_amount': paid,
      'due_date': '${due}T00:00:00.000000Z',
      'payments': payments,
    };

Finder _field(String label) => find.descendant(
      of: find.ancestor(of: find.textContaining(label), matching: find.byType(LabelledField)).last,
      matching: find.byType(TextField),
    );

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.tap(what);
  await tester.pumpAndSettle();
}

/// The field itself only opens a calendar.
void _setDate(WidgetTester tester, String label, String date) =>
    tester.widget<TextField>(_field(label)).controller!.text = date;

Future<void> _choose(WidgetTester tester, int dropdown, String option) async {
  await _tap(tester, find.byWidgetPredicate((w) => w is DropdownButton).at(dropdown));
  await _tap(tester, find.text(option).last);
}

Object? _sent(List<http.Request> requests, String method, String path) =>
    jsonDecode(requests.singleWhere((r) => r.method == method && r.url.path.endsWith(path)).body);

void main() {
  test('amounts are read without guessing', () {
    expect(
      ['120', ' 49.50 ', '1,200.5', '49,50', '1.200,50', '1e3', '-5', r'$5', '1.234', '', 'abc'].map(parseAmount),
      [120, 49.5, 1200.5, null, null, null, null, null, null, null, null],
    );
    expect([120, 49.5, 1200.05, 0, '0.30', null].map(exactMoneyText), [r'$120', r'$49.50', r'$1,200.05', r'$0', r'$0.30', r'$0']);
  });

  testWidgets('invoices show what is still to be paid first, and can be filtered and searched', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/finance/invoices',
      routes: {
        'GET /finance/invoices': [
          _invoice(1, 'Ana Chan', paid: 20.25),
          _invoice(2, 'Bopha Lim', due: '2026-01-31'),
          _invoice(3, 'Chan Dara', paid: 120.5),
        ],
      },
      body: (_) async {
        Matcher shows(bool visible) => visible ? findsOneWidget : findsNothing;
        void expectNames(bool ana, bool bopha, bool dara) {
          expect(find.text('Ana Chan'), shows(ana));
          expect(find.text('Bopha Lim'), shows(bopha));
          expect(find.text('Chan Dara'), shows(dara));
        }

        expectNames(true, true, false);
        expect(find.text(r'$220.75 still to be paid'), findsOneWidget);
        expect(find.text(r'$100.25'), findsOneWidget);
        await _tap(tester, find.text('Overdue (1)'));
        expectNames(false, true, false);
        await _tap(tester, find.text('Paid (1)'));
        expectNames(false, false, true);
        await _tap(tester, find.text('All (3)'));
        expectNames(true, true, true);
        await tester.enterText(find.byType(TextField).last, 'chan kampot');
        await tester.pumpAndSettle();
        expectNames(true, false, true);
      },
    );
  });

  testWidgets('a payment is checked, sent with its day, and shown', (tester) async {
    final routes = <String, Object?>{
      'GET /finance/invoices/1': _invoice(1, 'Ana Chan', paid: 20.25),
      'POST /finance/invoices/1/pay': <String, Object?>{},
    };
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/finance/invoices/1',
      routes: routes,
      body: (requests) async {
        await _tap(tester, find.text('Record payment'));
        expect(tester.widget<TextField>(_field('Amount received')).controller!.text, '100.25');
        await tester.enterText(_field('Amount received'), '100.26');
        _setDate(tester, 'Received on', '2099-01-01');
        await _tap(tester, find.text('Save payment'));
        expect(find.text(r'Only $100.25 is still to be paid.'), findsOneWidget);
        expect(find.text('Choose today or an earlier day.'), findsOneWidget);
        expect(requests.where((r) => r.method == 'POST'), isEmpty);

        // Pressing Enter keeps the field connected. Browsers no longer pass on what is typed after a new connection.
        await tester.showKeyboard(_field('Amount received'));
        tester.testTextInput.log.clear();
        final action = tester.widget<TextField>(_field('Amount received')).textInputAction;
        await tester.testTextInput.receiveAction(action ?? TextInputAction.done);
        await tester.pumpAndSettle();
        expect(find.text(r'Only $100.25 is still to be paid.'), findsOneWidget);
        expect(tester.testTextInput.log.map((call) => call.method), isNot(contains('TextInput.clearClient')));

        await tester.enterText(_field('Amount received'), '100.25');
        _setDate(tester, 'Received on', '2026-11-02');
        routes['GET /finance/invoices/1'] = _invoice(1, 'Ana Chan', paid: 120.5);
        await _tap(tester, find.text('Save payment'));
        expect(_sent(requests, 'POST', '/finance/invoices/1/pay'), {'paid_amount': 100.25, 'paid_on': '2026-11-02'});
        expect(find.text('Payment saved.'), findsOneWidget);
        expect(find.text('Record payment'), findsNothing); // nothing is left to pay
      },
    );
  });

  testWidgets('the director takes back a wrong payment, and only an invoice without payments is deleted', (tester) async {
    final paid = _invoice(1, 'Ana Chan', paid: 20.25, payments: [
      {'id': 9, 'amount': 20.25, 'paid_at': '2026-11-02T05:00:00Z', 'recorder': {'id': 4, 'name': 'Sok Dara'}},
    ]);
    final routes = <String, Object?>{
      'GET /finance/invoices/1': paid,
      'GET /finance/invoices': <Object>[],
      'DELETE /finance/payments/9': <String, Object?>{},
      'DELETE /finance/invoices/1': <String, Object?>{},
    };
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/finance/invoices/1',
      routes: routes,
      body: (requests) async {
        expect(find.text('Sok Dara'), findsOneWidget);
        expect(find.text('Delete invoice'), findsNothing);
        await _tap(tester, find.text('Remove'));
        routes['GET /finance/invoices/1'] = _invoice(1, 'Ana Chan');
        await _tap(tester, find.text('Remove payment'));
        expect(requests.where((r) => r.method == 'DELETE').single.url.path, endsWith('/finance/payments/9'));
        expect(find.text('Sok Dara'), findsNothing);

        await _tap(tester, find.text('Delete invoice'));
        await _tap(tester, find.text('Delete invoice').last);
        expect(requests.where((r) => r.method == 'DELETE').last.url.path, endsWith('/finance/invoices/1'));
        expect(find.text('No invoices yet.'), findsOneWidget);
      },
    );
  });

  testWidgets('a new invoice is for a student of the chosen branch', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/finance/invoices/add',
      routes: {
        'GET /branches': _branches,
        'GET /students': [
          {'id': 5, 'name': 'Ana Chan', 'branch_id': 1, 'grade_level': 'Grade 7', 'student_code': '10422'},
          {'id': 6, 'name': 'Ana Chan', 'branch_id': 1, 'grade_level': 'Grade 9', 'student_code': '10423'},
          {'id': 7, 'name': 'Ana Kim', 'branch_id': 2, 'grade_level': 'Grade 9', 'student_code': '10424'},
        ],
        'POST /finance/invoices': _invoice(1, 'Ana Chan'),
        'GET /finance/invoices': <Object>[],
      },
      body: (requests) async {
        await _choose(tester, 0, 'Kampot');
        await tester.enterText(_field('Student'), 'ana');
        await tester.pumpAndSettle();
        expect(find.text('Ana Chan'), findsNWidgets(2));
        expect(find.text('Ana Kim'), findsNothing);

        // A name alone could be either of them, so it is not enough.
        await tester.enterText(_field('What it is for'), 'Books');
        await tester.enterText(_field('Amount'), '49.50');
        _setDate(tester, 'Due date', '2027-01-31');
        await _tap(tester, find.text('Add invoice').last);
        expect(find.text('Choose one from the list.'), findsOneWidget);

        await tester.enterText(_field('Student'), 'ana 10423');
        await tester.pumpAndSettle();
        await _tap(tester, find.text('Grade 9 · 10423'));
        await _tap(tester, find.text('Add invoice').last);
        expect(_sent(requests, 'POST', '/finance/invoices'), {
          'branch_id': 1,
          'student_id': 6,
          'title': 'Books',
          'amount': 49.5,
          'due_date': '2027-01-31',
        });
        expect(find.text('No invoices yet.'), findsOneWidget);
      },
    );
  });

  testWidgets('another branch or another text forgets the chosen student', (tester) async {
    await openPortal(
      tester,
      role: 'school_director',
      route: '/director/finance/invoices/add',
      routes: {
        'GET /branches': _branches,
        'GET /students': [
          {'id': 5, 'name': 'Ana Chan', 'branch_id': 1},
          {'id': 7, 'name': 'Bo Kim', 'branch_id': 2},
        ],
      },
      body: (requests) async {
        Future<void> chooseAna() async {
          await tester.enterText(_field('Student'), 'an');
          await tester.pumpAndSettle();
          await _tap(tester, find.text('Ana Chan').last);
        }

        await _choose(tester, 0, 'Kampot');
        await chooseAna();
        await tester.enterText(_field('Student'), 'Ana Cha');
        await tester.pumpAndSettle();
        await _tap(tester, find.text('Add invoice').last);
        expect(find.text('Choose one from the list.'), findsOneWidget);

        await chooseAna();
        await _choose(tester, 0, 'Kep');
        expect(tester.widget<TextField>(_field('Student')).controller!.text, '');
        await _tap(tester, find.text('Add invoice').last);
        expect(find.text('Student is required.'), findsOneWidget);
        expect(requests.where((r) => r.method == 'POST'), isEmpty);
      },
    );
  });

  testWidgets('expenses are added and deleted', (tester) async {
    final routes = <String, Object?>{
      'GET /finance/expenses': <Object>[],
      'GET /branches': [_branches.first],
      'POST /finance/expenses': <String, Object?>{},
      'DELETE /finance/expenses/3': <String, Object?>{},
    };
    await openPortal(
      tester,
      role: 'branch_manager',
      permissions: {'view_finance': 'view', 'edit_fee_structure': 'edit'},
      route: '/director/finance/expenses',
      routes: routes,
      body: (requests) async {
        await _tap(tester, find.text('Add expense'));
        await _choose(tester, 0, 'Utilities');
        await tester.enterText(_field('Amount'), '80.25');
        _setDate(tester, 'Date', '2026-11-30');
        await tester.enterText(_field('Details'), 'Electricity');
        routes['GET /finance/expenses'] = [
          {'id': 3, 'category': 'Utilities', 'description': 'Electricity', 'amount': 80.25, 'incurred_on': '2026-11-30'},
        ];
        await _tap(tester, find.text('Save expense'));
        expect(_sent(requests, 'POST', '/finance/expenses'), {
          'branch_id': 1,
          'category': 'Utilities',
          'description': 'Electricity',
          'amount': 80.25,
          'incurred_on': '2026-11-30',
        });
        expect(find.text(r'$80.25 in total'), findsOneWidget);

        await _tap(tester, find.text('Delete'));
        routes['GET /finance/expenses'] = <Object>[];
        await _tap(tester, find.text('Delete expense'));
        expect(find.text('No expenses yet.'), findsOneWidget);
      },
    );
  });

  testWidgets('a manager who may only look gets no buttons to change anything', (tester) async {
    final routes = {
      'GET /finance/invoices': [_invoice(1, 'Ana Chan')],
      'GET /finance/invoices/1': _invoice(1, 'Ana Chan'),
      'GET /finance/expenses': [
        {'id': 3, 'category': 'Rent', 'amount': 80, 'incurred_on': '2026-11-30'},
      ],
      'GET /branches': [_branches.first],
    };
    for (final (page, shown, hidden) in [
      ('invoices', 'Ana Chan', 'Add invoice'),
      ('invoices/1', 'Nothing was paid yet.', 'Record payment'),
      ('invoices/1', 'Nothing was paid yet.', 'Delete invoice'),
      ('expenses', 'Rent', 'Add expense'),
      ('expenses', 'Rent', 'Delete'),
    ]) {
      await openPortal(
        tester,
        role: 'branch_manager',
        permissions: {'view_finance': 'view', 'manage_students_enrollment': 'edit'},
        route: '/director/finance/$page',
        routes: routes,
        body: (_) async {
          expect(find.text(shown), findsOneWidget, reason: page);
          expect(find.text(hidden), findsNothing, reason: page);
        },
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
