import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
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
        trailing: CircleButton(icon: Icons.settings_outlined, tooltip: 'Class settings', onPressed: loaded ? _openSettings : null),
        children: content(() {
          final today = asMap(_data['attendance_today']);
          final students = asInt(_class['students_count']) ?? 0;
          final average = asNum(_data['class_average']);
          final upNext = asMaps(_data['up_next']);
          return [
            HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(textOr(_class['subject']).toUpperCase(), style: const TextStyle(fontSize: 12, letterSpacing: 0.5)),
                  const SizedBox(height: 8),
                  Text(textOr(_class['name']), style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(
                    [
                      textOr(_class['room']),
                      if (_class['repeat_days'] is List) (_class['repeat_days'] as List).join(', '),
                      timeRange(_class['starts_at'], _class['ends_at']),
                    ].where((t) => t.isNotEmpty).join(' · '),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
            for (final (icon, tone, title, text, screen) in [
              (
                Icons.people_outline,
                Tone.info,
                'Attendance',
                asBool(today['submitted']) ? '${today['present']}/${today['total']} present today' : 'Not taken today',
                AttendanceTeacherScreen(schoolClass: _class),
              ),
              (
                Icons.school_outlined,
                Tone.info,
                'Student Directory',
                plural(students, 'student'),
                StudentListTeacherScreen(schoolClass: _class),
              ),
              (
                Icons.bar_chart,
                Tone.success,
                'Grades',
                average == null ? 'No grades yet' : '${percentText(average)} class average',
                GradeReportTeacherScreen(schoolClass: _class),
              ),
              (
                Icons.assignment_outlined,
                Tone.warning,
                'Assignments',
                '${asInt(_data['due_this_week']) ?? 0} due this week',
                AssignmentsTeacherScreen(schoolClass: _class),
              ),
              (
                Icons.menu_book_outlined,
                Tone.info,
                'Course Material',
                'Syllabus, readings, slides',
                CourseMaterialScreen(schoolClass: _class),
              ),
            ])
              AppCard(
                padding: EdgeInsets.zero,
                child: RowTile(leading: IconBox(icon, tone: tone), title: title, subtitle: text, onTap: () => open<void>(screen)),
              ),
            SectionTitle(
              'Up next',
              action: LinkButton('View all', onPressed: () => open<void>(AssignmentsTeacherScreen(schoolClass: _class))),
            ),
            if (upNext.isEmpty)
              const Note('Nothing is due soon.')
            else
              ListCard(
                children: [
                  for (final assignment in upNext)
                    RowTile(
                      leading: DateBox(parseTime(assignment['due_at'])!),
                      title: textOr(assignment['title']),
                      subtitle: dueText(assignment['due_at']),
                      onTap: () => open<void>(SubmissionsTeacherScreen(id: asInt(assignment['id'])!, schoolClass: _class)),
                    ),
                ],
              ),
          ];
        }),
      );
}

/// "Aug 16" as a small square.
class DateBox extends StatelessWidget {
  const DateBox(this.date, {super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: context.colors.primaryContainer, borderRadius: BorderRadius.circular(12)),
        child: Text.rich(
          TextSpan(
            text: '${months[date.month - 1]}\n',
            style: const TextStyle(fontSize: 11, height: 1.2),
            children: [TextSpan(text: '${date.day}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))],
          ),
          textAlign: TextAlign.center,
          textScaler: TextScaler.noScaling,
          style: TextStyle(color: context.colors.primaryText),
        ),
      );
}
