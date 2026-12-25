import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import '../shared/course_material_screen.dart';
import 'assignments_teacher_screen.dart';
import 'attendance_teacher_screen.dart';
import 'class_settings_teacher_screen.dart';
import 'grade_report_teacher_screen.dart';
import 'student_list_teacher_screen.dart';
import 'submissions_teacher_screen.dart';

class ClassDetailsTeacherScreen extends StatefulWidget {
  const ClassDetailsTeacherScreen({required this.id, super.key});

  final int id;

  @override
  State<ClassDetailsTeacherScreen> createState() => _ClassDetailsTeacherScreenState();
}

class _ClassDetailsTeacherScreenState extends State<ClassDetailsTeacherScreen> with Loads {
  Json _data = {};

  Json get _class => asMap(_data['class']);

  @override
  Future<VoidCallback> fetch() async {
    final data = asMap(await Api.instance.get('/classes/${widget.id}/overview'));
    return () => _data = data;
  }

  Future<void> _openSettings() async {
    final deleted = await push<bool>(context, ClassSettingsTeacherScreen(schoolClass: _class));
    if (!mounted) return;
    if (deleted ?? false) return Navigator.pop(context);
    await reload(quiet: true);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Class Details',
        onRefresh: reload,
        actions: [
          IconButton(
            tooltip: 'Class settings',
            onPressed: loaded ? _openSettings : null,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
        children: content(() {
          final today = asMap(_data['attendance_today']);
          final average = asNum(_data['class_average']);
          return [
            ClassHero(_class),
            ListCard(
              children: [
                for (final (icon, title, text, screen) in [
                  (
                    Icons.how_to_reg_outlined,
                    'Attendance',
                    asBool(today['submitted']) ? '${today['present']}/${today['total']} present today' : 'Not taken today',
                    AttendanceTeacherScreen(schoolClass: _class),
                  ),
                  (
                    Icons.assignment_outlined,
                    'Assignments',
                    '${asInt(_data['due_this_week']) ?? 0} due this week',
                    AssignmentsTeacherScreen(schoolClass: _class),
                  ),
                  (
                    Icons.bar_chart,
                    'Grades',
                    average == null ? 'No grades yet' : '${percentText(average)} class average',
                    GradeReportTeacherScreen(schoolClass: _class),
                  ),
                  (
                    Icons.people_outline,
                    'Student Directory',
                    plural(asInt(_class['students_count']) ?? 0, 'student'),
                    StudentListTeacherScreen(schoolClass: _class),
                  ),
                  (
                    Icons.menu_book_outlined,
                    'Course Material',
                    'Syllabus, readings, slides',
                    CourseMaterialScreen(schoolClass: _class),
                  ),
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
              asMaps(_data['up_next']),
              onOpen: (id) => open<void>(SubmissionsTeacherScreen(id: id, schoolClass: _class)),
              onAll: () => open<void>(AssignmentsTeacherScreen(schoolClass: _class)),
            ),
          ];
        }),
      );
}
