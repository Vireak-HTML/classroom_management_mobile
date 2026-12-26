import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_app/services/data.dart';

import 'support.dart';

Map<String, Object?> _answers() => {
      'GET /classes': [biology],
      'GET /announcements': <Object>[],
      'GET /assignments': <Object>[],
      'GET /assignments/summary': {'to_grade': 3, 'graded': 104},
      'GET /conversations': [conversation],
      'GET /conversations/5/messages': [
        {'id': 1, 'sender_id': 2, 'body': 'Can I resubmit my lab?', 'created_at': fromNow(const Duration(days: -1)), 'sender': {'id': 2, 'name': 'Avery Anderson'}},
      ],
      'POST /conversations/5/read': {'message': 'ok'},
      'POST /conversations/5/messages': {'id': 2},
      'GET /notifications': [
        {'id': 31, 'type': 'attendance', 'title': 'Marked absent', 'body': 'On Nov 4', 'data': {'school_class_id': 7}, 'read_at': null, 'created_at': fromNow(const Duration(days: -2))},
        {'id': 32, 'type': 'support', 'title': 'Welcome', 'body': null, 'data': <Object>[], 'read_at': 'x', 'created_at': fromNow(Duration.zero)},
      ],
      'POST /notifications/31/read': {'id': 31},
      'POST /notifications/read-all': {'marked_read': 1},
      'GET /calendar': (Object? _) => {
            'items': [
              {'kind': 'class', 'id': 7, 'date': isoDate(DateTime.now()), 'title': 'AP Biology', 'starts_at': '08:30 AM', 'ends_at': '10:00 AM', 'room': 'Lab 402', 'color': '#007432', 'teacher': 'Ms. Frizzle', 'students_count': 24},
              {'kind': 'assignment', 'id': 11, 'date': isoDate(DateTime.now()), 'title': 'Essay', 'starts_at': '11:59 PM', 'ends_at': null, 'class': 'AP Biology', 'color': null},
              {'kind': 'event', 'id': 8, 'date': isoDate(DateTime.now()), 'title': 'Dentist', 'type': 'reminder', 'starts_at': null, 'ends_at': null},
            ],
          },
      'GET /support/help-articles': [
        {'id': 1, 'category': 'Attendance', 'title': 'How do I take attendance?', 'content': 'Open your class.\nTap Attendance.', 'helpful_count': 0},
      ],
    };

void main() {
  testWidgets('chats with a student', (tester) async {
    final api = await startApp(tester, user: teacher, answers: _answers());
    await tapText(tester, 'Inbox');
    await tapText(tester, 'Avery Anderson');
    expect(find.text('Can I resubmit my lab?'), findsOneWidget);
    expect(api.called('POST /conversations/5/read'), isTrue);
    await tester.enterText(find.byType(TextField), ' Yes, until Friday. ');
    await tapOn(tester, find.byTooltip('Send'));
    expect(api.bodyOf('POST /conversations/5/messages'), {'body': 'Yes, until Friday.'});
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);

    // New messages appear without doing anything.
    final before = api.calls.length;
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(api.calls.length, greaterThan(before));
    expect(api.unknown, isEmpty);
  });

  testWidgets('an open chat only asks for new messages and keeps the earlier ones', (tester) async {
    Map<String, Object?> message(int id) =>
        {'id': id, 'sender_id': 2, 'body': 'Message $id', 'created_at': fromNow(Duration.zero), 'sender': {'id': 2, 'name': 'Avery Anderson'}};
    const call = 'GET /conversations/5/messages';
    final api = await startApp(tester, user: teacher, answers: {..._answers(), call: [for (var id = 1; id <= 7; id++) message(id)]}, size: const Size(360, 1200));
    await tapText(tester, 'Inbox');
    await tapText(tester, 'Avery Anderson');
    expect(api.bodyOf(call), isEmpty); // the first time everything
    int reads() => api.calls.where((c) => c.$1 == 'POST /conversations/5/read').length;
    expect(reads(), 1);

    // Message 8 was written before 9 but arrives after it.
    for (final (answer, after) in [([3, 4, 5, 6, 7, 9], '2'), ([4, 5, 6, 7, 8, 9], '3'), ([5, 6, 7, 8, 9], '4')]) {
      api.answers[call] = [for (final id in answer) message(id)];
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(api.bodyOf(call), {'after': after});
    }
    expect(reads(), 3); // nothing was new the last time
    double top(int id) => tester.getTopLeft(find.text('Message $id')).dy;
    for (var id = 1; id < 9; id++) {
      expect(top(id), lessThan(top(id + 1)));
    }
    expect(api.unknown, isEmpty);
  });

  testWidgets('a message can be sent before the earlier ones have loaded', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {..._answers(), 'GET /conversations/5/messages': 500});
    await tapText(tester, 'Inbox');
    await tapText(tester, 'Avery Anderson');
    expect(find.text('Try again'), findsOneWidget);
    api.answers['GET /conversations/5/messages'] = [
      {'id': 2, 'sender_id': 1, 'body': 'Hello', 'created_at': fromNow(Duration.zero), 'sender': teacher},
    ];
    await tester.enterText(find.byType(TextField), 'Hello');
    await tapOn(tester, find.byTooltip('Send'));
    expect(api.bodyOf('POST /conversations/5/messages'), {'body': 'Hello'});
    expect(find.text('Try again'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
  });

  testWidgets('a message that fails to send stays in the box', (tester) async {
    await startApp(tester, user: teacher, answers: {..._answers(), 'POST /conversations/5/messages': 500});
    await tapText(tester, 'Inbox');
    await tapText(tester, 'Avery Anderson');
    await tester.enterText(find.byType(TextField), 'Hello');
    await tapOn(tester, find.byTooltip('Send'));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Hello');
    expect(find.text('Error 500'), findsOneWidget);
  });

  testWidgets('writes to a whole class', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {
      ..._answers(),
      'GET /contacts': {
        'classes': [{'id': 7, 'name': 'AP Biology', 'students_count': 24}],
        'people': [{'id': 2, 'name': 'Avery Anderson', 'role': 'student'}],
      },
      'POST /conversations': {...conversation, 'id': 6, 'school_class_id': 7, 'subject': 'AP Biology'},
      'GET /conversations/6/messages': <Object>[],
    });
    await tapText(tester, 'Inbox');
    await tapOn(tester, find.byTooltip('New message'));
    await tester.enterText(find.byType(TextField), 'bio');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(api.bodyOf('GET /contacts'), {'q': 'bio'});
    await tapText(tester, 'AP Biology');
    await tester.enterText(find.byType(TextField), 'Essay due today');
    await tapOn(tester, find.byTooltip('Send'));
    expect(api.bodyOf('POST /conversations'), {'school_class_id': 7, 'body': 'Essay due today'});
  });

  testWidgets('the calendar shows a day, other weeks and own events', (tester) async {
    final api = await startApp(tester, user: student, answers: {..._answers(), 'DELETE /calendar-events/8': {'message': 'ok'}, 'POST /calendar-events': {'id': 9}});
    await tapText(tester, 'Calendar');
    expect(find.text('1 class today'), findsOneWidget);
    expect(find.text('Dentist'), findsOneWidget);
    await tapText(tester, 'Dentist');
    await tapText(tester, 'Delete');
    expect(api.called('DELETE /calendar-events/8'), isTrue);

    await tapOn(tester, find.byTooltip('Next week'));
    expect(find.text('Nothing planned for this day.'), findsOneWidget);
    final range = api.bodyOf('GET /calendar') as Map;
    expect(DateTime.parse(range['start'] as String).weekday, DateTime.monday);
    await tapText(tester, 'Back to today');

    await tapOn(tester, find.byTooltip('New event'));
    await tester.enterText(field('Title'), 'Study for the exam');
    await tapText(tester, 'Exam');
    await tapText(tester, 'Save event');
    expect(api.bodyOf('POST /calendar-events'), containsPair('event_date', isoDate(DateTime.now())));
    expect(api.bodyOf('POST /calendar-events'), containsPair('type', 'exam'));
    expect(api.unknown, isEmpty);
  });

  testWidgets('notifications are filtered, opened and marked as read', (tester) async {
    final api = await startApp(tester, user: student, answers: {..._answers(), 'GET /classes/7/overview': {'class': biology, 'up_next': <Object>[], 'grades_visible': false}});
    await tapText(tester, 'Account');
    expect(find.text('1 new'), findsOneWidget);
    await tapText(tester, 'Notifications');
    expect(find.text('Welcome'), findsOneWidget);
    await tapText(tester, 'Attendance');
    expect(find.text('Welcome'), findsNothing);
    await tapText(tester, 'Marked absent');
    expect(api.called('POST /notifications/31/read'), isTrue);
    expect(find.text('Class Details'), findsOneWidget);
    expect(api.unknown, isEmpty);
  });

  testWidgets('dark mode and text size are applied and saved', (tester) async {
    final api = await startApp(tester, user: student, answers: {..._answers(), 'PATCH /account/preferences': student});
    await tapText(tester, 'Account');
    await tapText(tester, 'Settings');
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(tester.getSemantics(find.text('Appearance')).label, isNot(contains('Language'))); // read out as its own row
    semantics.dispose();
    await tapText(tester, 'Appearance');
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
    await tapText(tester, 'Dark');
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    expect(api.bodyOf('PATCH /account/preferences'), {'appearance': 'dark'});
    expect(Theme.of(tester.element(find.text('Theme'))).brightness, Brightness.dark);

    api.answers['PATCH /account/preferences'] = 500;
    await tapText(tester, 'Light');
    expect(Theme.of(tester.element(find.text('Theme'))).brightness, Brightness.dark); // not saved, so undone
  });

  testWidgets('settings, profile, password and help work', (tester) async {
    final api = await startApp(tester, user: student, answers: {
      ..._answers(),
      'PATCH /account/preferences': student,
      'PATCH /account/profile': {...student, 'name': 'Avery A.'},
      'POST /account/avatar': {...student, 'avatar_url': null},
      'POST /account/password': {'message': 'ok'},
      'POST /support/help-articles/1/feedback': {'message': 'ok'},
      'POST /support/tickets': {'id': 1},
      'POST /auth/logout-all': {'message': 'ok'},
    });
    await tapText(tester, 'Account');
    await tapText(tester, 'Edit profile');
    expect(find.textContaining('.invalid'), findsNothing);
    await tapText(tester, 'Change photo');
    await tapText(tester, 'Choose from library');
    expect(api.called('POST /account/avatar'), isTrue);
    await tester.enterText(field('Full name'), 'Avery A.');
    await tapText(tester, 'Save changes');
    expect(api.bodyOf('PATCH /account/profile'), {'name': 'Avery A.', 'phone': ''}); // no made-up email is sent back
    expect(find.text('Avery A.'), findsOneWidget);

    // A new email takes the password, because the email can reset it.
    await tapText(tester, 'Edit profile');
    expect(find.text('Your password'), findsNothing);
    await tester.enterText(field('Email'), 'avery@school.edu');
    await tester.pump();
    await tapText(tester, 'Save changes');
    expect(find.text('Enter your password.'), findsOneWidget);
    await tester.enterText(field('Your password'), 'secret123');
    await tapText(tester, 'Save changes');
    expect(api.bodyOf('PATCH /account/profile'), allOf(containsPair('email', 'avery@school.edu'), containsPair('current_password', 'secret123')));

    await tapText(tester, 'Help & support');
    await tapText(tester, 'How do I take attendance?');
    expect(find.text('Tap Attendance.'), findsOneWidget);
    await tapText(tester, 'Yes');
    expect(find.text('Thanks for your feedback.'), findsOneWidget);
    await tapText(tester, 'Still stuck? Contact support');
    await tester.enterText(field('Subject'), 'Wrong room');
    await tester.enterText(field('Message'), 'My class shows the old room.');
    await tapText(tester, 'Send message');
    expect(api.bodyOf('POST /support/tickets')['subject'], 'Wrong room');
    await goBack(tester);
    await goBack(tester);

    await tapText(tester, 'Settings');
    expect(find.text('1.2.3'), findsOneWidget);
    await tapText(tester, 'Attendance alerts');
    expect(api.bodyOf('PATCH /account/preferences'), {'notification_preferences': {'attendance_alerts': false}});
    await tapText(tester, 'Terms & privacy');
    await tapText(tester, 'Privacy Policy');
    expect(find.text('2. Who can see it'), findsOneWidget);
    await goBack(tester);

    await tapText(tester, 'Change password');
    await tester.enterText(field('Current password'), 'old-secret');
    await tester.enterText(field('New password'), 'new-secret');
    await tester.enterText(field('Confirm new password'), 'new-secret');
    await tapText(tester, 'Update password');
    expect(jsonEncode(api.bodyOf('POST /account/password')), contains('new-secret'));

    await tapText(tester, 'Sign out of all devices');
    await tapText(tester, 'Sign out');
    expect(find.text('Welcome back'), findsOneWidget);
    expect(api.unknown, isEmpty);
  });

  testWidgets('the largest text still fits a small phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await startApp(tester, user: {...student, 'text_scale': '1.00'}, answers: _answers(), size: const Size(320, 640));
    for (final tab in ['Calendar', 'Inbox', 'Account', 'Classes']) {
      await tapText(tester, tab);
      expect(find.text(tab), findsWidgets);
    }
    // An overflow anywhere above fails the test by itself.
  });

  testWidgets('a message does not cover the button to add something', (tester) async {
    await startApp(tester, user: teacher, answers: {..._answers(), 'POST /calendar-events': {'id': 9}});
    await tapText(tester, 'Calendar');
    await tapOn(tester, find.byTooltip('New event'));
    await tester.enterText(field('Title'), 'Study');
    await tester.pump();
    await tapText(tester, 'Save event');
    final message = find.descendant(of: find.byType(SnackBar), matching: find.byType(Material)).first;
    expect(tester.getRect(message).bottom, lessThanOrEqualTo(tester.getRect(find.byType(FloatingActionButton)).top));
    await tapOn(tester, find.byTooltip('New event')); // and it can be tapped right away
    expect(find.text('New Event'), findsOneWidget);
  });

  testWidgets('scrolling past the end does not stretch the page, and pulling down still refreshes', (tester) async {
    final api = await startApp(tester, user: teacher, answers: _answers());
    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
    int loads() => api.calls.where((c) => c.$1 == 'GET /classes').length;
    final before = loads();
    await tester.fling(find.byType(SingleChildScrollView).first, const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(loads(), greaterThan(before));
  });

  testWidgets('a short page starts at the top', (tester) async {
    await startApp(tester, user: teacher, answers: _answers());
    await tapText(tester, 'Inbox');
    expect(tester.getTopLeft(find.byType(SearchBar)).dy, lessThan(100));
  });

  testWidgets('with large text the answers for attendance go below the name', (tester) async {
    final answers = {
      ..._answers(),
      'GET /classes/7/students': {'students': [student]},
      'GET /classes/7/attendance': {'records': <Object>[]},
    };
    for (final (scale, below) in [(1.0, false), (1.5, true)]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await startApp(tester, user: teacher, answers: answers, size: const Size(320, 640));
      await tapText(tester, 'Take attendance');
      final name = tester.getRect(find.text('Avery Anderson'));
      expect(tester.getRect(find.byTooltip('Late')).top >= name.bottom, below, reason: 'text scale $scale');
    }
  });

  test('times and dates', () {
    expect(clockMinutes('12:05 AM'), 5);
    expect(clockMinutes('12:00 PM'), 720);
    expect(clockMinutes('13:30'), 810);
    expect(clockMinutes('soon'), isNull);
    expect(clockText(0, 5), '12:05 AM');
    expect(clockText(13, 30), '01:30 PM');
    expect(meetsOn({'repeat_days': ['Mon', 'wednesday']}, DateTime(2026, 11, 11)), isTrue); // a Wednesday
    expect(meetsOn({'repeat_days': null}, DateTime(2026, 11, 11)), isFalse);
    expect(codeText('ABC123'), 'ABC-123');
    expect(numberText('18.50'), '18.5');
    expect(midSentence('Yesterday, 11:59 PM'), 'yesterday, 11:59 PM');
    expect(midSentence('Wed, Dec 16'), 'Wed, Dec 16');
    expect(dueText(null), 'No due date');
  });
}
