import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import '../message/chat_screen.dart';

class StudentDetailTeacherScreen extends StatefulWidget {
  const StudentDetailTeacherScreen({required this.schoolClass, required this.studentId, super.key});

  final Json schoolClass;
  final int studentId;

  @override
  State<StudentDetailTeacherScreen> createState() => _StudentDetailTeacherScreenState();
}

class _StudentDetailTeacherScreenState extends State<StudentDetailTeacherScreen> with Loads {
  Json _student = {};

  @override
  Future<VoidCallback> fetch() async {
    final student = asMap(await Api.instance.get('/classes/${widget.schoolClass['id']}/students/${widget.studentId}'));
    return () => _student = student;
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Student',
        subtitle: textOr(widget.schoolClass['name']),
        onRefresh: reload,
        bottom: loaded ? AppButton('Message student', onPressed: () => push<void>(context, ChatScreen(person: _student))) : null,
        children: content(() {
          final work = asMaps(_student['recent_work']);
          return [
            ProfileCard(_student, detail: StudentTile.idText(_student)),
            EvenRow(
              children: [
                StatTile(value: percentText(_student['average_grade']), label: 'Grade'),
                StatTile(value: textOr(_student['letter'], '–'), label: 'Letter'),
                StatTile(value: percentText(_student['attendance_rate']), label: 'Attendance'),
              ],
            ),
            const SectionTitle('Recent work'),
            if (work.isEmpty)
              const Note('No assignments yet.')
            else
              ListCard(
                children: [
                  for (final w in work)
                    RowTile(
                      title: textOr(w['title']),
                      subtitle: switch (parseTime(w['submitted_at'])) {
                        null => dueText(w['due_at']),
                        final at => 'Turned in ${midSentence(momentText(at))}',
                      },
                      end: WorkPill(w['status'], score: w['score'], points: w['points']),
                    ),
                ],
              ),
          ];
        }),
      );
}
