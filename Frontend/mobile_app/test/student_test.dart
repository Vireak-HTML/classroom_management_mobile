import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_app/services/files.dart';

import 'support.dart';

Map<String, Object?> _work(int id, String title, Duration due, {String? status, Object? score, String? feedback, bool late = true}) => {
      'id': id,
      'title': title,
      'instructions': 'Read chapter 15.',
      'points': 20,
      'due_at': fromNow(due),
      'status': 'published',
      'allow_late_submissions': late,
      'school_class': biology,
      'submissions': [
        if (status != null)
          {
            'id': 90,
            'status': status,
            'score': score,
            'feedback': feedback,
            'file_url': 'https://files.test/uploads/2/essay.pdf',
            'submitted_at': fromNow(const Duration(hours: -1)),
          },
      ],
    };

Map<String, Object?> _answers() => {
      'GET /classes': [biology],
      'GET /announcements': [
        {'id': 4, 'title': 'Spring Spirit Week', 'message': 'Pajama day is on Tuesday.', 'is_read': false, 'sent_at': fromNow(const Duration(hours: -2))},
      ],
      'GET /announcements/4': {'id': 4, 'title': 'Spring Spirit Week', 'message': 'Pajama day is on Tuesday.', 'sent_at': fromNow(const Duration(hours: -2))},
      'POST /announcements/4/read': {'read_at': 'now'},
      'GET /classes/7/overview': {
        'class': biology,
        'up_next': [_work(21, 'Reading guide', const Duration(days: 2))],
        'grades_visible': true,
        'average_grade': 94,
        'letter': 'A',
        'attendance_rate': 98.2,
        'absences': 2,
        'missing_work': 1,
      },
      'GET /assignments': [
        _work(21, 'Reading guide', const Duration(days: 2)),
        _work(22, 'Old essay', const Duration(days: -2)),
        _work(23, 'Closed quiz', const Duration(days: -3), late: false),
        _work(24, 'Source analysis', const Duration(days: 1), status: 'turned_in'),
        _work(25, 'Midterm', const Duration(days: -9), status: 'graded', score: '18.50', feedback: 'Great work'),
      ],
      'GET /assignments/21': _work(21, 'Reading guide', const Duration(days: 2)),
      'GET /assignments/22': _work(22, 'Old essay', const Duration(days: -2)),
      'GET /assignments/24': _work(24, 'Source analysis', const Duration(days: 1), status: 'turned_in'),
      'GET /assignments/25': _work(25, 'Midterm', const Duration(days: -9), status: 'graded', score: '18.50', feedback: 'Great work'),
      'GET /classes/7/my-grades': {
        'grades_visible': true,
        'average_grade': 92,
        'letter': 'A-',
        'completed': 14,
        'total': 15,
        'top_percent': 10,
        'recent': [
          {'title': 'Lab report', 'score': '48.00', 'points': 50, 'percent': 96, 'letter': 'A+', 'feedback': 'Exceptional', 'graded_at': fromNow(const Duration(days: -4))},
        ],
        'term_progress': [
          {'month': '2026-09', 'average': 84},
          {'month': '2026-10', 'average': 88.5},
          {'month': '2026-11', 'average': 96},
        ],
      },
      'GET /classes/7/students': {
        'students': [
          {'id': 2, 'name': 'Avery Anderson'},
          {'id': 3, 'name': 'Chloe Kim'},
        ],
      },
      'GET /classes/7/study-groups': [
        {'id': 6, 'name': 'Lab partners', 'members_count': 2, 'meets_on': 'Thursday', 'joined': 0},
      ],
      'GET /classes/7/materials': [
        {'id': 1, 'unit_name': 'Unit 4', 'title': 'Chapter 8', 'type': 'reading', 'file_url': 'https://files.test/ch8.pdf'},
        {'id': 2, 'unit_name': 'Unit 3', 'title': 'Lab video', 'type': 'video', 'file_url': 'https://videos.test/1'},
      ],
      'GET /conversations': [conversation],
      'GET /notifications': <Object>[],
    };

void main() {
  testWidgets('reads the newest announcement', (tester) async {
    final api = await startApp(tester, user: student, answers: _answers());
    await tapText(tester, 'Read details');
    expect(find.text('Pajama day is on Tuesday.'), findsWidgets);
    expect(api.called('POST /announcements/4/read'), isTrue);
    api.answers['GET /announcements'] = <Object>[];
    await goBack(tester);
    expect(find.text('Read details'), findsNothing);
    expect(api.unknown, isEmpty);
  });

  testWidgets('joins a class with a code', (tester) async {
    final api = await startApp(tester, user: student, answers: {
      ..._answers(),
      'GET /classes': <Object>[],
      'POST /classes/join': 404,
    });
    await tapOn(tester, find.text('Join a class'));
    await tester.enterText(field('Class code'), 'abc-123');
    await tapText(tester, 'Join class');
    expect(find.text('Error 404'), findsOneWidget); // stays open with the reason
    api.answers['POST /classes/join'] = biology;
    api.answers['GET /classes'] = [biology];
    await tapText(tester, 'Join class');
    expect(api.bodyOf('POST /classes/join'), {'class_code': 'abc-123'});
    expect(find.text(biology['name']! as String), findsOneWidget);
    expect(find.textContaining('You joined'), findsOneWidget);
  });

  testWidgets('does not call a class ongoing when nobody knows when it ends', (tester) async {
    final started = {...biology, 'starts_at': '12:00 AM'};
    await startApp(tester, user: student, answers: {
      ..._answers(),
      'GET /classes': [
        {...started, 'id': 7, 'name': 'Open end', 'ends_at': null},
        {...started, 'id': 8, 'name': 'All day', 'ends_at': '11:59 PM'},
      ],
    });
    expect(find.text('Open end'), findsOneWidget);
    expect(find.text('Ongoing'), findsOneWidget); // only the class with an end time
  });

  testWidgets('sees work by status and turns in an overdue essay', (tester) async {
    final api = await startApp(tester, user: student, answers: {..._answers(), 'POST /uploads': {'url': 'https://files.test/uploads/2/e.pdf'}, 'POST /assignments/22/submit': {'id': 1}});
    await tapText(tester, biology['name']! as String);
    expect(find.text('94% A'), findsOneWidget);
    expect(find.text('1 overdue'), findsOneWidget);
    await tapText(tester, 'Assignments');
    expect(find.text('2 overdue'), findsOneWidget);
    expect(find.textContaining('does not accept late work'), findsOneWidget);

    await tapText(tester, 'Old essay');
    expect(find.text('This will be marked as late.'), findsOneWidget);
    await tapText(tester, 'Submit work');
    expect(find.textContaining('Upload a file or paste'), findsOneWidget);
    await tapText(tester, 'Tap to upload a file');
    await tapText(tester, 'Submit work');
    expect(api.bodyOf('POST /assignments/22/submit')['file_url'], 'https://files.test/uploads/2/e.pdf');
    expect(find.text('Work submitted.'), findsOneWidget);
    expect(api.unknown, isEmpty);
  });

  testWidgets('takes work back only until it is graded', (tester) async {
    final api = await startApp(tester, user: student, answers: {..._answers(), 'DELETE /assignments/24/submit': {'message': 'ok'}});
    await tapText(tester, biology['name']! as String);
    await tapText(tester, 'Assignments');
    await tapText(tester, 'Midterm');
    expect(find.text('18.5/20'), findsOneWidget);
    expect(find.text('Great work'), findsOneWidget);
    expect(find.text('Unsubmit'), findsNothing);
    await tapText(tester, 'Attached file');
    expect((Files.instance as FakeFiles).opened, hasLength(1));
    await goBack(tester);

    await tapText(tester, 'Source analysis');
    await tapText(tester, 'Unsubmit');
    await tapText(tester, 'Keep it');
    expect(api.called('DELETE /assignments/24/submit'), isFalse);
    await tapText(tester, 'Unsubmit');
    await tester.tap(find.text('Unsubmit').last);
    await tester.pumpAndSettle();
    expect(api.called('DELETE /assignments/24/submit'), isTrue);
  });

  testWidgets('grades, material and classmates open', (tester) async {
    final api = await startApp(tester, user: student, answers: {..._answers(), 'POST /study-groups/6/join': {'joined': true}});
    await tapText(tester, biology['name']! as String);
    await tapText(tester, 'Grade Breakdown');
    expect(find.text('Current grade · top 10%'), findsOneWidget);
    expect(find.text('Exceptional'), findsOneWidget);
    await goBack(tester);

    await tapText(tester, 'Course Material');
    await tapText(tester, 'Chapter 8');
    expect((Files.instance as FakeFiles).opened, ['https://files.test/ch8.pdf']);
    await tapText(tester, 'Video');
    expect(find.text('Chapter 8'), findsNothing);
    await goBack(tester);

    await tapText(tester, 'Classmates');
    expect(find.text('Avery Anderson'), findsNothing); // not listed as their own classmate
    await tapText(tester, 'Join');
    expect(api.called('POST /study-groups/6/join'), isTrue);
    await tapOn(tester, find.byTooltip('Message Chloe Kim'));
    expect(find.text('Say hello.'), findsOneWidget);
    expect(api.unknown, isEmpty);
  });

  testWidgets('hidden grades stay hidden', (tester) async {
    await startApp(tester, user: student, answers: {
      ..._answers(),
      'GET /classes/7/my-grades': {'grades_visible': false, 'average_grade': null, 'completed': 1, 'total': 2, 'recent': <Object>[], 'term_progress': <Object>[]},
    });
    await tapText(tester, biology['name']! as String);
    await tapText(tester, 'Grade Breakdown');
    expect(find.textContaining('hidden grades'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    expect(find.text('Graded work'), findsNothing);
  });

  testWidgets('starts a study group, and says why when that fails', (tester) async {
    final api = await startApp(tester, user: student, answers: {..._answers(), 'POST /classes/7/study-groups': 500});
    await tapText(tester, biology['name']! as String);
    await tapText(tester, 'Classmates');
    await tapText(tester, 'New group');
    await tapText(tester, 'Create group');
    expect(find.text('Enter a name for the group.'), findsOneWidget);
    expect(api.called('POST /classes/7/study-groups'), isFalse);
    await tester.enterText(field('Name'), 'Exam prep');
    await tapText(tester, 'Thu');
    await tapText(tester, 'Create group');
    expect(find.text('Error 500'), findsOneWidget); // what was typed is still there
    api.answers['POST /classes/7/study-groups'] = {'id': 7};
    await tapText(tester, 'Create group');
    expect(api.bodyOf('POST /classes/7/study-groups'), {'name': 'Exam prep', 'meets_on': 'Thursday'});
    expect(find.text('Create group'), findsNothing);
  });

  testWidgets('asks before leaving work that was not submitted', (tester) async {
    await startApp(tester, user: student, answers: _answers());
    await tapText(tester, biology['name']! as String);
    await tapText(tester, 'Reading guide'); // straight from "Up next"
    await tester.enterText(field('Note to teacher (optional)'), 'Page 2 is missing');
    await tester.pump();
    await goBack(tester);
    await tapText(tester, 'Keep editing');
    expect(find.text('Page 2 is missing'), findsOneWidget);
    await goBack(tester);
    await tapText(tester, 'Discard');
    expect(find.text('Class Details'), findsOneWidget);
  });

  testWidgets('an error offers to try again', (tester) async {
    final api = await startApp(tester, user: student, answers: {..._answers(), 'GET /classes': 500});
    expect(find.text('Error 500'), findsOneWidget);
    api.answers['GET /classes'] = [biology];
    await tapText(tester, 'Try again');
    expect(find.text(biology['name']! as String), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
