import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../services/files.dart';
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
        title: 'Grades',
        subtitle: textOr(widget.schoolClass['name']),
        onRefresh: reload,
        children: content(() {
          final summary = asMap(_data['summary']);
          final students = asMaps(_data['students']);
          return [
            GradeHero(
              label: 'Class average',
              grade: summary['class_average'],
              trailing: students.isEmpty
                  ? null
                  : IconButton(tooltip: 'Export grades', onPressed: busy ? null : _export, icon: const Icon(Icons.download)),
            ),
            if (asNum(summary['class_average']) != null)
              EvenRow(
                children: [
                  StatTile(value: percentText(summary['highest']), label: 'Highest'),
                  StatTile(value: percentText(summary['lowest']), label: 'Lowest'),
                ],
              ),
            SectionTitle(
              'Student roster',
              subtitle: _sorts[_sort],
              action: LinkButton('Sort', icon: Icons.swap_vert, onPressed: _chooseSort),
            ),
            if (students.isEmpty)
              const Note('No students yet.', center: true)
            else
              ListCard(children: [for (final s in students) _row(s)]),
          ];
        }),
      );

  Widget _row(Json s) => StudentTile(
        s,
        detail: StudentTile.idText(s),
        end: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: Space.xs,
          children: [
            Text(percentText(s['average_grade']), style: context.text.titleSmall),
            if (s['letter'] != null) Pill('${s['letter']}', tone: _tone(s['average_grade'])),
          ],
        ),
        onTap: () => open<void>(StudentDetailTeacherScreen(schoolClass: widget.schoolClass, studentId: asInt(s['id'])!)),
      );
}
