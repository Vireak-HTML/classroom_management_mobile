import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import '../message/chat_screen.dart';
import '../shared/course_material_screen.dart';
import 'assignments_student_screen.dart';
import 'classmates_screen.dart';
import 'grade_detail_screen.dart';
import 'submit_work_screen.dart';

class ClassDetailsStudentScreen extends StatefulWidget {
  const ClassDetailsStudentScreen({required this.id, super.key});

  final int id;

  @override
  State<ClassDetailsStudentScreen> createState() => _ClassDetailsStudentScreenState();
}

class _ClassDetailsStudentScreenState extends State<ClassDetailsStudentScreen> with Loads {
  Json _data = {};

  @override
  Future<VoidCallback> fetch() async {
    final data = asMap(await Api.instance.get('/classes/${widget.id}/overview'));
    return () => _data = data;
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Class Details',
        onRefresh: reload,
        children: content(() {
          final c = asMap(_data['class']);
          final teacher = asMap(c['teacher']);
          final upNext = asMaps(_data['up_next']);
          final absences = asInt(_data['absences']) ?? 0;
          final missing = asInt(_data['missing_work']) ?? 0;
          return [
            ClassHero(c),
            if (teacher.isNotEmpty)
              ListCard(
                children: [
                  PersonTile(
                    teacher,
                    subtitle: 'Teacher',
                    trailing: IconButton(
                      tooltip: 'Message ${teacher['name']}',
                      onPressed: () => push<void>(context, ChatScreen(person: teacher)),
                      icon: const Icon(Icons.chat_bubble_outline),
                    ),
                  ),
                ],
              ),
            EvenRow(
              children: [
                StatTile(
                  value: joinText([percentText(_data['average_grade']), _data['letter']], ' '),
                  label: 'Grade',
                  note: asBool(_data['grades_visible']) ? null : 'Hidden by teacher',
                ),
                StatTile(
                  value: percentText(_data['attendance_rate']),
                  label: 'Attendance',
                  note: absences > 0 ? plural(absences, 'absence') : null,
                ),
                StatTile(
                  value: '${upNext.length}',
                  label: 'Due soon',
                  note: missing > 0 ? '$missing overdue' : null,
                ),
              ],
            ),
            ListCard(
              children: [
                for (final (icon, title, text, screen) in [
                  (Icons.assignment_outlined, 'Assignments', 'Past and upcoming work', AssignmentsStudentScreen(schoolClass: c)),
                  (Icons.menu_book_outlined, 'Course Material', 'Syllabus, readings, slides', CourseMaterialScreen(schoolClass: c)),
                  (Icons.bar_chart, 'Grade Breakdown', 'Scores and feedback', GradeDetailScreen(schoolClass: c)),
                  (Icons.people_outline, 'Classmates', 'Messages and study groups', ClassmatesScreen(schoolClass: c)),
                ])
                  RowTile(
                    leading: SquareBadge(child: Icon(icon)),
                    title: title,
                    subtitle: text,
                    onTap: () => open<void>(screen),
                  ),
              ],
            ),
            UpNext(
              upNext,
              onOpen: (id) => open<void>(SubmitWorkScreen(id: id, className: textOr(c['name']))),
              onAll: () => open<void>(AssignmentsStudentScreen(schoolClass: c)),
            ),
          ];
        }),
      );
}
