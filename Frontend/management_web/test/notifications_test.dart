import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:management_web/features/notifications/news.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';
import 'sample_data.dart';

/// The portal asks for news once. After that the server tells the browser.
void main() {
  Map<String, Object?> item(int id, {bool read = false}) => {
        'id': id,
        'title': 'Request $id',
        'body': 'From Kep.',
        'read_at': read ? '2026-12-01T08:00:00Z' : null,
        'created_at': '2026-12-01T08:00:00Z',
      };

  const address = {
    'endpoint': 'https://fcm.googleapis.com/fcm/send/one',
    'keys': {'p256dh': 'p', 'auth': 'a'},
  };

  /// A browser where the person has given this [permission].
  void browser(String? permission, {String? answer}) {
    var now = permission;
    News.instance
      ..permission = (() => now)
      ..subscribe = (key) async {
        expect(key, 'server-key');
        now = answer ?? now;
        return now == 'granted' ? address : null;
      };
    addTearDown(() => News.instance
      ..permission = (() => null)
      ..subscribe = ((_) async => null)
      ..items = []);
  }

  Map<String, Object?> routes(List<Object?> notifications) => {
        ...sampleRoutes,
        'GET /notifications': notifications,
        'POST /notifications/read-all': {'marked_read': 2},
        'PUT /account/push': {'active': true},
        // The key comes with the profile.
        'GET /auth/me': {'id': 1, 'name': 'Test User', 'role': 'school_director', 'browser_push_key': 'server-key'},
      };

  Iterable<String> paths(List<http.Request> requests) =>
      requests.map((r) => '${r.method} ${r.url.path.replaceFirst('/api/v1', '')}');

  testWidgets('the bell counts what is new, without asking again and again', (tester) async {
    browser(null);
    await openPortal(tester, role: 'school_director', route: '/director/staff', routes: routes([item(2), item(1), item(3, read: true)]), body: (requests) async {
      expect(find.byTooltip('Notifications, 2 not read yet'), findsOneWidget);
      await tester.pump(const Duration(minutes: 30));
      expect(paths(requests).where((p) => p == 'GET /notifications'), hasLength(1));

      await tester.tap(find.byTooltip('Notifications, 2 not read yet'));
      await tester.pumpAndSettle();
      expect(find.text('Turn on'), findsNothing); // this browser has no notifications
      await tester.tap(find.text('Mark all as read'));
      await tester.pumpAndSettle();
      expect(paths(requests).last, 'POST /notifications/read-all');
      expect(find.byTooltip('Notifications'), findsOneWidget);
    });
  });

  testWidgets('coming back to the tab looks for news only while the server can’t tell', (tester) async {
    Future<int> loadsAfterReturning(String? permission) async {
      browser(permission);
      var loads = 0;
      await openPortal(tester, role: 'school_director', route: '/director/staff', routes: routes([]), profile: const {'browser_push_key': 'server-key'}, body: (requests) async {
        for (final state in ['hidden', 'inactive', 'resumed']) {
          await tester.binding.defaultBinaryMessenger.handlePlatformMessage('flutter/lifecycle', const StringCodec().encodeMessage('AppLifecycleState.$state'), (_) {});
        }
        await tester.pumpAndSettle();
        loads = paths(requests).where((p) => p == 'GET /notifications').length;
      });
      await tester.pumpWidget(const SizedBox());
      return loads;
    }

    expect(await loadsAfterReturning('default'), 2);
    expect(await loadsAfterReturning('granted'), 1);
  });

  testWidgets('turning it on registers this browser once', (tester) async {
    browser('default', answer: 'granted');
    await openPortal(tester, role: 'school_director', route: '/director/staff', routes: routes([]), profile: const {'browser_push_key': 'server-key'}, body: (requests) async {
      expect(paths(requests), isNot(contains('PUT /account/push'))); // never without a click
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Turn on'));
      await tester.pumpAndSettle();
      final sent = requests.singleWhere((r) => r.url.path.endsWith('/account/push'));
      expect(jsonDecode(sent.body), {'subscription': address});
      expect(find.text('Turn on'), findsNothing);
    });
  });

  testWidgets('a person who says no is told how to change that', (tester) async {
    browser('default', answer: 'denied');
    await openPortal(tester, role: 'school_director', route: '/director/staff', routes: routes([]), profile: const {'browser_push_key': 'server-key'}, body: (requests) async {
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Turn on'));
      await tester.pumpAndSettle();
      expect(find.textContaining('blocks notifications'), findsOneWidget);
      expect(paths(requests), isNot(contains('PUT /account/push')));
    });
  });

  testWidgets('news updates the bell and an open panel', (tester) async {
    browser('granted');
    final answers = routes([]);
    await openPortal(tester, role: 'school_director', route: '/director/staff', routes: answers, profile: const {'browser_push_key': 'server-key'}, body: (requests) async {
      expect(paths(requests), contains('PUT /account/push')); // yes was said on another day
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      expect(find.text('No notifications yet.'), findsOneWidget);

      answers['GET /notifications'] = [item(9)];
      await News.instance.refresh();
      await tester.pumpAndSettle();
      expect(find.text('Request 9'), findsOneWidget);
      expect(find.byTooltip('Notifications, 1 not read yet'), findsOneWidget);
    });
  });

  testWidgets('a failing registration doesn’t get in the way', (tester) async {
    browser('granted');
    await openPortal(tester, role: 'school_director', route: '/director/staff', routes: {...routes([item(1)]), 'PUT /account/push': 500}, profile: const {'browser_push_key': 'server-key'}, body: (_) async {
      expect(find.byTooltip('Notifications, 1 not read yet'), findsOneWidget);
      expect(find.text('Dara Sok'), findsOneWidget);
    });
  });

  testWidgets('the settings page says whether notifications are on', (tester) async {
    browser('granted');
    await openPortal(tester, role: 'school_director', route: '/director/settings/notifications', routes: routes([]), profile: const {'browser_push_key': 'server-key'}, body: (_) async {
      expect(find.textContaining('Notifications are on in this browser'), findsOneWidget);
    });
  });
}
