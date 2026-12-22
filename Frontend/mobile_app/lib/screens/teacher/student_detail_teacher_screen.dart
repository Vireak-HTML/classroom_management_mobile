import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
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

  static (String, Tone) _work(Json work) => switch (work['status']) {
        'graded' => ('${numberText(work['score'])}/${numberText(work['points'])}', Tone.success),
        'turned_in' => ('Turned in', Tone.info),
        'late' => ('Late', Tone.warning),
        'missing' => ('Missing', Tone.danger),
        _ => ('Pending', Tone.neutral),
      };

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Student',
        onRefresh: reload,
        bottom: loaded ? AppButton('Message student', onPressed: () => push<void>(context, ChatScreen(person: _student))) : null,
        children: content(() {
          final work = asMaps(_student['recent_work']);
          return [
            AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Avatar(name: _student['name'], url: _student['avatar_url'], size: 68),
                  const SizedBox(height: 14),
                  Text(
                    textOr(_student['name']),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w500, color: context.colors.onSurface),
                  ),
                  const SizedBox(height: 6),
                  Note('Student ID ${textOr(_student['student_code'], '–')} · ${widget.schoolClass['name']}', center: true),
                ],
              ),
            ),
            EvenRow(
              children: [
                StatTile(value: percentText(_student['average_grade']), label: 'Grade'),
                StatTile(value: textOr(_student['letter'], '–'), label: 'Letter'),
                StatTile(value: percentText(_student['attendance_rate']), label: 'Attendance'),
              ],
            ),
            const SectionLabel('Recent work'),
            if (work.isEmpty)
              const Note('No assignments yet.')
            else
              ListCard(
                children: [
                  for (final w in work)
                    RowTile(
                      title: textOr(w['title']),
                      subtitle: w['submitted_at'] != null
                          ? 'Turned in ${midSentence(momentText(parseTime(w['submitted_at'])!))}'
                          : dueText(w['due_at']),
                      trailing: Pill(_work(w).$1, tone: _work(w).$2),
                    ),
                ],
              ),
          ];
        }),
      );
}
