import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../services/files.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import 'student_detail_teacher_screen.dart';

const _sorts = {
  'name_asc': 'Name A–Z',
  'name_desc': 'Name Z–A',
  'grade_desc': 'Grade, high to low',
  'grade_asc': 'Grade, low to high',
  'attention': 'Needs attention first',
};

class GradeReportTeacherScreen extends StatefulWidget {
  const GradeReportTeacherScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<GradeReportTeacherScreen> createState() => _GradeReportTeacherScreenState();
}

class _GradeReportTeacherScreenState extends State<GradeReportTeacherScreen> with Loads, Busy {
  Json _data = {};
  String _sort = 'name_asc';

  String get _path => '/classes/${widget.schoolClass['id']}';

  @override
  Future<VoidCallback> fetch() async {
    final data = asMap(await Api.instance.get('$_path/students', {'sort': _sort}));
    return () => _data = data;
  }

  Future<void> _chooseSort() async {
    final sort = await choose(context, title: 'Sort students', options: _sorts, selected: _sort);
    if (sort == null || !mounted) return;
    _sort = sort;
    await reload();
  }

  Future<void> _export() async {
    final withAttendance = await choose(
      context,
      title: 'Export grades',
      options: const {true: 'Grades and attendance (CSV)', false: 'Grades only (CSV)'},
    );
    if (withAttendance == null) return;
    await run(() async {
      final file = await Api.instance.download(
        '$_path/grade-report/export',
        {'format': 'csv', 'include_attendance': withAttendance ? 1 : 0},
      );
      final name = '${textOr(widget.schoolClass['name'], 'class').toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}-grades.csv';
      if (await Files.instance.save(name, file, mimeType: 'text/csv') && mounted) showMessage(context, 'Grades saved.');
    });
  }

  static Tone _tone(Object? grade) => switch (asNum(grade)) {
        null => Tone.neutral,
        >= 90 => Tone.success,
        >= 75 => Tone.info,
        >= 60 => Tone.warning,
        _ => Tone.danger,
      };

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Grade Report',
        onRefresh: reload,
        children: content(() {
          final summary = asMap(_data['summary']);
          final students = asMaps(_data['students']);
          final average = asNum(summary['class_average']);
          return [
            HeroCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(textOr(widget.schoolClass['name']), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 10),
                        Text(
                          average == null ? 'No grades yet' : percentText(average),
                          style: TextStyle(fontSize: average == null ? 24 : 42, height: 1.1, fontWeight: FontWeight.w600),
                        ),
                        if (average != null) const Text('class average', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                  if (students.isNotEmpty)
                    CircleButton(icon: Icons.download, tooltip: 'Export grades', onPressed: busy ? null : _export),
                ],
              ),
            ),
            if (average != null)
              EvenRow(
                children: [
                  StatTile(value: percentText(summary['highest']), label: 'Highest'),
                  StatTile(value: percentText(summary['lowest']), label: 'Lowest'),
                ],
              ),
            SectionTitle(
              'Student roster',
              action: TextButton.icon(
                onPressed: _chooseSort,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.swap_vert, size: 18),
                label: const Text('Sort'),
              ),
            ),
            if (students.isEmpty)
              const Note('No students yet.', center: true)
            else
              ListCard(
                children: [
                  for (final s in students)
                    RowTile(
                      leading: Avatar(name: s['name'], url: s['avatar_url'], size: 38),
                      title: textOr(s['name']),
                      subtitle: (asInt(s['missing_work']) ?? 0) > 0
                          ? 'Missing ${plural(asInt(s['missing_work'])!, 'assignment')}'
                          : 'Student ID: ${textOr(s['student_code'], '–')}',
                      subtitleColor: (asInt(s['missing_work']) ?? 0) > 0 ? context.colors.danger : null,
                      trailing: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(percentText(s['average_grade']), style: TextStyle(fontSize: 14, color: context.colors.onSurface)),
                          if (s['letter'] != null) ...[
                            const SizedBox(height: 4),
                            Pill('${s['letter']}', tone: _tone(s['average_grade'])),
                          ],
                        ],
                      ),
                      onTap: () => open<void>(
                        StudentDetailTeacherScreen(schoolClass: widget.schoolClass, studentId: asInt(s['id'])!),
                      ),
                    ),
                ],
              ),
          ];
        }),
      );
}
