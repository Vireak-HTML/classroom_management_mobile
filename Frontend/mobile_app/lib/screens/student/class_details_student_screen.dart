import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import '../message/chat_screen.dart';
import '../shared/course_material_screen.dart';
import 'assignments_student_screen.dart';
import 'classmates_screen.dart';
import 'grade_detail_screen.dart';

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
          final next = upNext.isEmpty ? null : parseTime(upNext.first['due_at']);
          return [
            AppCard(
              child: Row(
                children: [
                  Avatar(name: teacher['name'], url: teacher['avatar_url'], size: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          textOr(c['name']).toUpperCase(),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: context.colors.primaryText),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          textOr(teacher['name'], 'No teacher yet'),
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: context.colors.onSurface),
                        ),
                      ],
                    ),
                  ),
                  if (teacher.isNotEmpty)
                    IconButton(
                      tooltip: 'Message ${teacher['name']}',
                      onPressed: () => push<void>(context, ChatScreen(person: teacher)),
                      icon: Icon(Icons.chat_bubble_outline, color: context.colors.primaryText),
                    ),
                ],
              ),
            ),
            HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Current grade', style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 8),
                  if (!asBool(_data['grades_visible']))
                    const Text('Your teacher has hidden grades for this class.', style: TextStyle(fontSize: 16, height: 1.4))
                  else if (_data['average_grade'] == null)
                    const Text('No grades yet', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600))
                  else
                    Text.rich(
                      TextSpan(
                        text: percentText(_data['average_grade']),
                        style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w600),
                        children: [TextSpan(text: '  ${textOr(_data['letter'])}', style: const TextStyle(fontSize: 19))],
                      ),
                    ),
                ],
              ),
            ),
            EvenRow(
              children: [
                StatTile(
                  value: percentText(_data['attendance_rate']),
                  label: 'Attendance',
                  note: absences > 0 ? plural(absences, 'absence') : null,
                ),
                StatTile(
                  value: '${upNext.length}',
                  label: 'Due soon',
                  note: missing > 0
                      ? '$missing overdue'
                      : next == null
                          ? null
                          : 'Next: ${momentText(next).split(', ').first.toLowerCase() == 'today' ? 'today' : dayText(next)}',
                ),
              ],
            ),
            const SectionLabel('Resources'),
            ListCard(
              children: [
                for (final (icon, title, text, screen) in [
                  (Icons.description_outlined, 'Assignments', 'Past and upcoming work', AssignmentsStudentScreen(schoolClass: c)),
                  (Icons.school_outlined, 'Course Material', 'Syllabus, readings, slides', CourseMaterialScreen(schoolClass: c)),
                  (Icons.bar_chart, 'Grade Breakdown', 'Scores and feedback', GradeDetailScreen(schoolClass: c)),
                  (Icons.people_outline, 'Classmates', 'Connect with study groups', ClassmatesScreen(schoolClass: c)),
                ])
                  RowTile(leading: IconBox(icon), title: title, subtitle: text, onTap: () => open<void>(screen)),
              ],
            ),
          ];
        }),
      );
}
