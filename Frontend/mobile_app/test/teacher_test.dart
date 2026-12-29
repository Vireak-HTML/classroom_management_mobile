import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_app/services/files.dart';

import 'support.dart';

final _essay = {
  'id': 11,
  'title': 'Photosynthesis Essay',
  'instructions': 'Write one page.',
  'points': 50,
  'due_at': fromNow(const Duration(hours: 5)),
  'status': 'published',
  'allow_late_submissions': true,
  'notify_students': true,
  'turned_in_count': 2,
  'to_grade_count': 1,
  'updated_at': fromNow(const Duration(hours: -3)),
  'school_class': biology,
};

const _stats = {'average_grade': 88.5, 'letter': 'B+', 'attendance_rate': 95, 'absences': 1, 'missing_work': 0, 'status': 'on_track'};
const _roster = [
  {'id': 2, 'name': 'Avery Anderson', 'student_code': '10422', 'avatar_url': null, ..._stats},
  {
    'id': 3,
    'name': 'Chloe Kim with a very long family name indeed',
    'student_code': '10745',
    'avatar_url': null,
    'average_grade': 58,
    'letter': 'F',
    'attendance_rate': null,
    'absences': 0,
    'missing_work': 2,
    'status': 'at_risk',
  },
];

Map<String, Object?> _answers() => {
      'GET /classes': [biology],
      'GET /classes/7/overview': {
        'class': biology,
        'up_next': [_essay],
        'attendance_today': {'submitted': false, 'present': 0, 'total': 2},
        'class_average': 73.2,
        'due_this_week': 1,
      },
      'GET /classes/7/students': {
        'total': 2,
        'summary': {'class_average': 73.2, 'highest': 88.5, 'lowest': 58},
        'students': _roster,
      },
      'GET /classes/7/attendance': {'records': <Object>[]},
      'POST /classes/7/attendance': {'message': 'ok'},
      'GET /classes/7/students/2': {
        ..._roster.first,
        'recent_work': [
          {'assignment_id': 11, 'title': 'Essay', 'points': 50, 'due_at': fromNow(const Duration(days: -1)), 'status': 'graded', 'score': '46.00', 'submitted_at': fromNow(const Duration(days: -2))},
          {'assignment_id': 12, 'title': 'Quiz', 'points': 10, 'due_at': null, 'status': 'pending', 'score': null, 'submitted_at': null},
        ],
      },
      'GET /assignments': [_essay],
      'GET /assignments/11': _essay,
      'GET /assignments/11/submissions': [
        {'id': 90, 'student_id': 2, 'student': _roster[0], 'status': 'turned_in', 'score': null, 'google_doc_url': 'https://docs.google.com/x', 'note_to_teacher': 'Sorry for the typos', 'submitted_at': fromNow(const Duration(hours: -1))},
        {'student_id': 3, 'student': _roster[1], 'status': 'missing', 'score': null},
      ],
      'GET /classes/7/materials': <Object>[],
      'GET /conversations': <Object>[],
      'GET /notifications': <Object>[],
      'GET /assignments/summary': {'to_grade': 1, 'graded': 12},
      'GET /calendar': {'items': <Object>[]},
    };

void main() {
  testWidgets('takes attendance: everybody is present until tapped', (tester) async {
    final api = await startApp(tester, user: teacher, answers: _answers());
    await tapText(tester, 'Take attendance');
    await tapText(tester, 'Avery Anderson');
    await tapText(tester, 'Avery Anderson');
    await tapText(tester, 'Submit attendance');
    expect(api.bodyOf('POST /classes/7/attendance')['records'], [
      {'student_id': 2, 'status': 'absent'},
      {'student_id': 3, 'status': 'present'},
    ]);
    expect(find.text('Attendance submitted.'), findsOneWidget);
    expect(find.text('My Classes'), findsOneWidget);
    expect(api.unknown, isEmpty);
  });

  testWidgets('one tap on a letter marks a student, and unsaved marks are not lost by accident', (tester) async {
    final api = await startApp(tester, user: teacher, answers: _answers());
    await tapText(tester, 'Take attendance');
    await tapOn(tester, find.byTooltip('Late').first);
    await goBack(tester);
    await tapText(tester, 'Keep editing');
    await tapText(tester, 'Submit attendance');
    expect(api.bodyOf('POST /classes/7/attendance')['records'], [
      {'student_id': 2, 'status': 'late'},
      {'student_id': 3, 'status': 'present'},
    ]);
  });

  testWidgets('every class page opens and shows its data', (tester) async {
    final api = await startApp(tester, user: teacher, answers: _answers());
    await tapText(tester, biology['name']! as String);
    expect(find.text('73.2% class average'), findsOneWidget);
    for (final (page, text) in [
      ('Attendance', 'Submit attendance'),
      ('Student Directory', 'Needs attention 1'),
      ('Grades', 'Student roster'),
      ('Assignments', '2/24 turned in · 1 to grade'),
      ('Course Material', 'No material yet'),
    ]) {
      await tapText(tester, page);
      expect(find.text(text), findsOneWidget, reason: page);
      await goBack(tester);
    }
    await tapText(tester, 'Student Directory');
    await tapText(tester, 'Avery Anderson');
    expect(find.text('46/50'), findsOneWidget);
    await tapText(tester, 'Message student');
    expect(find.text('No messages yet'), findsOneWidget);
    expect(api.unknown, isEmpty);
  });

  testWidgets('grades a submission and refuses too many points', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {..._answers(), 'POST /submissions/90/grade': {'id': 90}});
    await tapText(tester, biology['name']! as String);
    await tapText(tester, 'Photosynthesis Essay');
    expect(find.text('Remind missing students (1)'), findsOneWidget);
    await tapText(tester, 'Avery Anderson');
    expect(find.textContaining('Sorry for the typos'), findsOneWidget);
    await tapText(tester, 'Google Doc');
    expect((Files.instance as FakeFiles).opened, ['https://docs.google.com/x']);

    await tester.enterText(field('Score out of 50'), '60');
    await tapText(tester, 'Save grade');
    expect(find.text('Enter a score from 0 to 50.'), findsOneWidget);
    expect(api.called('POST /submissions/90/grade'), isFalse);
    await tester.enterText(field('Score out of 50'), '46,5');
    await tester.enterText(field('Feedback (optional)'), 'Well done');
    await tapText(tester, 'Save grade');
    expect(api.bodyOf('POST /submissions/90/grade'), {'score': 46.5, 'feedback': 'Well done'});
    expect(find.text('Grade saved.'), findsOneWidget);
  });

  testWidgets('creates a class and goes on to adding students', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {
      ..._answers(),
      'POST /classes': biology,
      'POST /classes/7/invites': {
        'enrolled': [{'id': 2}],
        'invited': ['new@school.edu'],
        'skipped': <Object>[],
      },
    });
    await tapOn(tester, find.byTooltip('New class'));
    await tapText(tester, 'Create class');
    expect(find.textContaining('Enter a class name'), findsOneWidget);
    await tester.enterText(field('Class name'), 'AP Biology');
    await tapOn(tester, find.bySemanticsLabel('Mon'));
    await tapOn(tester, find.bySemanticsLabel('Wed'));
    await tapText(tester, 'Create class');
    final sent = api.bodyOf('POST /classes');
    expect(sent['repeat_days'], ['Mon', 'Wed']);
    expect(sent['subject'], 'Science'); // from the profile
    expect(find.text('ABC-123'), findsOneWidget);

    await tester.enterText(field('Student emails'), 'avery@school.edu, new@school.edu');
    await tapText(tester, 'Send invite');
    expect(api.bodyOf('POST /classes/7/invites')['emails'], ['avery@school.edu', 'new@school.edu']);
    expect(find.text('1 student added to the class.'), findsOneWidget);
    expect(find.text('1 invite email sent to people without an account.'), findsOneWidget);
  });

  testWidgets('says which invite emails were not sent', (tester) async {
    await startApp(tester, user: teacher, answers: {
      ..._answers(),
      'POST /classes': biology,
      'POST /classes/7/invites': {
        'enrolled': <Object>[],
        'invited': <Object>[],
        'not_emailed': ['new@school.edu'],
        'skipped': <Object>[],
      },
    });
    await tapOn(tester, find.byTooltip('New class'));
    await tester.enterText(field('Class name'), 'AP Biology');
    await tapText(tester, 'Create class');
    await tester.enterText(field('Student emails'), 'new@school.edu');
    await tapText(tester, 'Send invite');
    expect(find.textContaining('could not be sent to new@school.edu.'), findsOneWidget);
    expect(find.textContaining('sent to people without an account'), findsNothing);
    await tapText(tester, 'OK');
    expect(find.text('new@school.edu'), findsOneWidget); // still in the field
  });

  testWidgets('asks for an end time when a class has a start time', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {..._answers(), 'POST /classes': biology});
    await tapOn(tester, find.byTooltip('New class'));
    await tester.enterText(field('Class name'), 'AP Biology');
    await tapOn(tester, find.text('Choose').first);
    await tapText(tester, 'OK');
    await tapText(tester, 'Create class');
    expect(find.text('Choose when the class ends.'), findsOneWidget);
    expect(api.called('POST /classes'), isFalse);
    await tapOn(tester, find.byTooltip('Clear'));
    await tapText(tester, 'Create class');
    expect(api.bodyOf('POST /classes')['starts_at'], isNull);
  });

  testWidgets('publishes an assignment with a file', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {
      ..._answers(),
      'POST /uploads': {'url': 'https://files.test/uploads/1/a.pdf'},
      'POST /assignments': _essay,
    });
    await tapText(tester, biology['name']! as String);
    await tapText(tester, 'Assignments');
    await tapOn(tester, find.byTooltip('New assignment'));
    await tester.enterText(field('Title'), 'Cell lab');
    await tapText(tester, 'Tap to upload a file');
    expect(find.text('essay.pdf'), findsOneWidget);
    await tapText(tester, 'Publish');
    final sent = api.bodyOf('POST /assignments');
    expect(sent['status'], 'published');
    expect(sent['points'], 100);
    expect(sent['school_class_id'], 7);
    expect(sent['attachment_url'], 'https://files.test/uploads/1/a.pdf');
    expect(find.text('Assignment published.'), findsOneWidget);
  });

  testWidgets('class settings are saved, and undone when saving fails', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {..._answers(), 'PATCH /classes/7': 500});
    await tapText(tester, biology['name']! as String);
    await tapOn(tester, find.byTooltip('Class settings'));
    SwitchListTile grades() => tester.widget(find.widgetWithText(SwitchListTile, 'Show grades to students'));
    await tapText(tester, 'Show grades to students');
    expect(api.bodyOf('PATCH /classes/7'), {'show_grades_to_students': false});
    expect(grades().value, isTrue);
    api.answers['PATCH /classes/7'] = biology;
    await tapText(tester, 'Show grades to students');
    expect(grades().value, isFalse);

    api.answers['DELETE /classes/7'] = {'message': 'ok'};
    await tapText(tester, 'Delete class');
    await tapText(tester, 'Delete');
    expect(api.called('DELETE /classes/7'), isTrue);
    expect(find.text('My Classes'), findsOneWidget); // back at the list
  });

  testWidgets('exports grades', (tester) async {
    await startApp(tester, user: teacher, answers: {..._answers(), 'GET /classes/7/grade-report/export': 'csv'});
    await tapText(tester, biology['name']! as String);
    await tapText(tester, 'Grades');
    await tapOn(tester, find.byTooltip('Export grades'));
    await tapText(tester, 'Grades only (CSV)');
    expect((Files.instance as FakeFiles).saved.single, 'ap-biology-with-a-fairly-long-class-name-grades.csv');
  });
}
