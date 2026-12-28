import 'dart:convert';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:management_web/app/menu.dart';
import 'package:management_web/core/api/api_service.dart';
import 'package:management_web/widgets/states.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';
import 'sample_data.dart';

GoRouter _router(WidgetTester tester) => GoRouter.of(tester.element(find.byType(Navigator).last));

/// The address the browser shows.
String _address(WidgetTester tester) => '${_router(tester).state.uri}';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('going back to a list keeps its filter and does not load it again', (tester) async {
    await openPortal(tester, role: 'school_director', route: '/director/students', routes: sampleRoutes, body: (requests) async {
      int loads() => requests.where((r) => r.url.path.endsWith('/students')).length;

      await _tap(tester, find.widgetWithText(ChoiceChip, 'Grade 7'));
      expect(find.text('Vichheka Phommachanh-Keomany'), findsNothing);
      await _tap(tester, find.text('Ana Chan'));
      expect(_address(tester), '/director/students/11?grade=Grade+7');

      await _tap(tester, find.text('Students').last); // above the title
      expect(_address(tester), '/director/students?grade=Grade+7');
      expect(find.text('Ana Chan'), findsOneWidget);
      expect(find.text('Vichheka Phommachanh-Keomany'), findsNothing);
      expect(loads(), 1);
    });
  });

  testWidgets('a list shows what was changed on a page above it, without a loading state', (tester) async {
    final routes = {...sampleRoutes, 'PATCH /students/5': sampleRoutes['GET /students/5']};
    await openPortal(tester, role: 'school_director', route: '/director/students', routes: routes, body: (requests) async {
      await _tap(tester, find.text('Vichheka Phommachanh-Keomany'));
      await _tap(tester, find.text('Edit student'));
      routes['GET /students'] = [
        {...(sampleRoutes['GET /students']! as List).first as Map<String, dynamic>, 'name': 'New Name'},
      ];
      await _tap(tester, find.text('Save changes'));
      expect(find.text('Student saved.'), findsOneWidget);
      expect(_address(tester), '/director/students/5');

      _router(tester).go('/director/students');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(AppLoading), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('New Name'), findsOneWidget);
    });
  });

  testWidgets('a page opened from its address has the list above it', (tester) async {
    await openPortal(tester, role: 'school_director', route: '/director/staff/4', routes: sampleRoutes, body: (requests) async {
      // The page comes first, then the numbers in the menu and on the bell. The list below waits until someone goes there.
      expect(requests.map((r) => r.url.path), ['/api/v1/staff/4', '/api/v1/approvals', '/api/v1/notifications']);
      await _tap(tester, find.text('Staff').last);
      expect(find.text('Dara Sok'), findsOneWidget);
    });
  });

  testWidgets('leaving the page closes an open dialog', (tester) async {
    await openPortal(tester, role: 'school_director', route: '/director/approvals', routes: sampleRoutes, body: (_) async {
      await _tap(tester, find.text('Reject'));
      expect(find.byType(Dialog), findsOneWidget);
      _router(tester).go('/director/branches');
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Kep'), findsOneWidget);
    });
  });

  testWidgets('signing in opens the page that was asked for', (tester) async {
    final routes = {
      ...sampleRoutes,
      'POST /auth/login': {
        'token': 't',
        'user': {'id': 1, 'name': 'Test User', 'role': 'school_director'},
      },
    };
    await openPortal(tester, route: '/director/staff?branch=8', routes: routes, body: (requests) async {
      await tester.enterText(find.byType(TextField).first, 'a@b.test');
      await tester.enterText(find.byType(TextField).last, 'secret');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(jsonDecode(requests.first.body), {'email': 'a@b.test', 'password': 'secret', 'device_id': isA<String>()});
      expect(_address(tester), '/director/staff?branch=8');
      expect(find.text('Dara Sok'), findsOneWidget);
      expect(find.text('Sokunthea Chanthavong-Rattanakosin'), findsNothing);
    });
  });

  testWidgets('signing in never leads to another website or an unknown page', (tester) async {
    for (final next in ['https://evil.test/director/', '//evil.test', '/nowhere', '/director/nowhere']) {
      final routes = {
        ...sampleRoutes,
        'POST /auth/login': {
          'token': 't',
          'user': {'id': 1, 'name': 'Test User', 'role': 'school_director'},
        },
      };
      final route = Uri(path: '/signin', queryParameters: {'next': next}).toString();
      await openPortal(tester, route: route, routes: routes, body: (_) async {
        await tester.enterText(find.byType(TextField).first, 'a@b.test');
        await tester.enterText(find.byType(TextField).last, 'secret');
        await _tap(tester, find.text('Sign in'));
        expect(_address(tester), '/director/dashboard', reason: next);
        await tester.pumpWidget(const SizedBox());
        ApiService.instance.endSession();
      });
    }
  });

  testWidgets('the keyboard skips the menu, and reaches and opens a row', (tester) async {
    await openPortal(tester, role: 'school_director', route: '/director/announcements/6', routes: sampleRoutes, body: (_) async {
      await _press(tester, LogicalKeyboardKey.tab);
      final skipLink = find.widgetWithText(FilledButton, 'Skip to the content');
      expect(tester.widget<FilledButton>(skipLink).focusNode!.hasPrimaryFocus, isTrue);
      await _press(tester, LogicalKeyboardKey.enter);
      await _press(tester, LogicalKeyboardKey.enter); // the first control of the page: up to the list
      expect(_address(tester), '/director/announcements');
      final row = find.text('Parent meeting on Friday afternoon in the main hall');
      for (var i = 0; i < 40 && !Focus.of(tester.element(row)).hasPrimaryFocus; i++) {
        await _press(tester, LogicalKeyboardKey.tab);
      }
      await _press(tester, LogicalKeyboardKey.enter);
      expect(_address(tester), '/director/announcements/6');
    });
  });

  testWidgets('the keyboard goes through the whole menu before the page, also in a low window', (tester) async {
    await openPortal(tester, role: 'school_director', route: '/director/staff', routes: sampleRoutes, size: const Size(1440, 400), body: (_) async {
      bool onItem(String label) =>
          Focus.of(tester.element(find.descendant(of: find.byType(AppMenu), matching: find.text(label)))).hasPrimaryFocus;
      await _press(tester, LogicalKeyboardKey.tab); // Skip to the content
      await _press(tester, LogicalKeyboardKey.tab);
      expect(onItem('Dashboard'), isTrue);
      for (var i = 0; i < 10; i++) {
        await _press(tester, LogicalKeyboardKey.tab);
      }
      expect(onItem('Settings'), isTrue);
      await _press(tester, LogicalKeyboardKey.tab);
      final focused = find.byElementPredicate((e) => e == FocusManager.instance.primaryFocus!.context);
      expect(find.ancestor(of: focused, matching: find.byTooltip('Make the menu smaller')), findsOneWidget);
    });
  });

  testWidgets('a form explains each mistake at its field and goes to the first one', (tester) async {
    await openPortal(tester, role: 'school_director', route: '/director/staff/add', routes: sampleRoutes, body: (requests) async {
      await tester.enterText(find.byType(EditableText).at(1), 'Dara');
      await tester.enterText(find.byType(EditableText).at(2), 'not an email');
      await _tap(tester, find.widgetWithText(FilledButton, 'Add staff'));
      expect(find.text('Enter an email address like name@school.edu.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(find.text('Branch is required.'), findsOneWidget);
      expect(tester.widget<EditableText>(find.byType(EditableText).at(2)).focusNode.hasFocus, isTrue);

      // Of two mistakes side by side, the left one comes first.
      await tester.enterText(find.byType(EditableText).at(1), '');
      await _tap(tester, find.widgetWithText(FilledButton, 'Add staff'));
      expect(tester.widget<EditableText>(find.byType(EditableText).at(1)).focusNode.hasFocus, isTrue);
      expect(requests.where((r) => r.method == 'POST'), isEmpty);
    });
  });

  testWidgets('on a phone the menu opens from the side and closes again', (tester) async {
    await openPortal(tester, role: 'school_director', route: '/director/students', routes: sampleRoutes, size: const Size(380, 700), body: (_) async {
      expect(find.byType(AppMenu), findsNothing);
      await _tap(tester, find.byTooltip('Open the menu'));
      await _tap(tester, find.descendant(of: find.byType(AppMenu), matching: find.text('Branches')));
      expect(_address(tester), '/director/branches');
      expect(find.byType(AppMenu), findsNothing);
    });
  });

  testWidgets('screen readers get the current page, the headings and the table', (tester) async {
    final semantics = tester.ensureSemantics();
    await openPortal(tester, role: 'school_director', route: '/director/staff', routes: sampleRoutes, body: (_) async {
      final menu = find.descendant(of: find.byType(AppMenu), matching: find.bySemanticsLabel('Staff'));
      expect(tester.getSemantics(menu.first), isSemantics(label: 'Staff', isLink: true, isSelected: true));
      expect(tester.getSemantics(find.text('Staff').last), isSemantics(label: 'Staff', isHeader: true));
      expect(find.bySemanticsLabel(RegExp(r'^Approvals, \d+ waiting$')), findsOneWidget);
      expect(find.semantics.byPredicate((n) => n.getSemanticsData().role == SemanticsRole.table), findsOne);
      expect(find.semantics.byPredicate((n) => n.getSemanticsData().role == SemanticsRole.row), findsExactly(3));
    });
    semantics.dispose();
  });

  testWidgets('a slow page shows its shape and says when it takes long', (tester) async {
    final shape = find.descendant(of: find.byType(AppLoading), matching: find.byType(FadeTransition));
    await tester.pumpWidget(const MaterialApp(home: AppLoading()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(shape, findsNothing); // a quick answer does not flicker
    await tester.pump(const Duration(seconds: 1));
    expect(shape, findsOneWidget);
    await tester.pump(const Duration(seconds: 8));
    expect(find.textContaining('Still loading'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
