import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'open_portal.dart';
import 'sample_data.dart';

/// Opens every page and collects what is wrong: errors, such as something that does not fit, and
/// what [check] finds.
Future<void> _onEveryPage(WidgetTester tester, Size size, {Future<List<String>> Function()? check}) => openPortal(
      tester,
      role: 'school_director',
      route: samplePages.first,
      routes: sampleRoutes,
      size: size,
      body: (_) async {
        final problems = <String>[];
        for (final page in samplePages) {
          GoRouter.of(tester.element(find.byType(Navigator).last)).go(page);
          await tester.pumpAndSettle();
          final error = tester.takeException();
          problems.addAll([
            if (error != null) '$page: $error',
            if (find.text('Server Error').evaluate().isNotEmpty) '$page: did not load',
            if (check != null)
              for (final problem in await check()) '$page: $problem',
          ]);
        }
        expect(problems, isEmpty);
      },
    );

void main() {
  for (final width in [320.0, 600.0, 800.0, 1024.0, 1440.0]) {
    testWidgets('every page fits in a window of ${width.round()}', (tester) async {
      await _onEveryPage(tester, Size(width, 800));
    });
  }

  testWidgets('every page fits with text twice as large', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _onEveryPage(tester, const Size(1024, 800));
  });

  testWidgets('every page has named controls that are large enough', (tester) async {
    final semantics = tester.ensureSemantics();
    await _onEveryPage(tester, const Size(1440, 2400), check: () async {
      return [
        for (final rule in [
          labeledTapTargetGuideline,
          const MinimumTapTargetGuideline(size: Size(24, 24), link: 'https://www.w3.org/TR/WCAG22/#target-size-minimum'),
        ])
          if (await rule.evaluate(tester) case Evaluation(passed: false, :final reason?)) reason,
      ];
    });
    semantics.dispose();
  });
}
