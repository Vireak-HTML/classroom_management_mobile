import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorStudentsScreen extends StatefulWidget {
  const DirectorStudentsScreen({super.key});

  @override
  State<DirectorStudentsScreen> createState() => _DirectorStudentsScreenState();
}

class _DirectorStudentsScreenState extends State<DirectorStudentsScreen> with ApiScreen {
  List<Map<String, dynamic>> _students = [];
  Map<String, dynamic> _summary = {};
  List<String> _gradeLevels = [];
  String? _grade;

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final results = await Future.wait<Object>([api.getStudents(), api.getStudentsSummary(), api.getSchoolSettings()]);
    return () {
      _students = asMaps(results[0]);
      _summary = asMap(results[1]);
      // Students can still have a grade level that is no longer in the settings.
      _gradeLevels = {
        ...asTexts(asMap(results[2])['grade_levels']),
        for (final s in _students) ?(s['grade_level'] as String?),
      }.toList();
    };
  }

  Future<void> _open(String route, {Object? arguments}) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    if (mounted) load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final branchCount = _students.map((s) => s['branch_id']).nonNulls.toSet().length;
    final shown = _students.where((s) => _grade == null || s['grade_level'] == _grade).toList();
    final concerns = asInt(_summary['attendance_concerns']) ?? 0;

    return DirectorShell(
      activeNav: 'Students',
      title: 'Students',
      subtitle: loading || error != null
          ? 'Everyone enrolled in your school'
          : ApiService.instance.isDirector
              ? '${plural(_students.length, 'student')} across ${plural(branchCount, 'branch', 'branches')}'
              : '${plural(_students.length, 'student')} in ${ApiService.instance.branchLabel}',
      headerAction: ApiService.instance.can('manage_students_enrollment')
          ? DirectorButton('Add student', onPressed: () => _open('/director/students/add'))
          : null,
      child: content(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DirectorCardRow(
              children: [
                DirectorStatCard(label: 'Enrolled', value: '${asInt(_summary['enrolled']) ?? 0}', note: 'students'),
                DirectorStatCard(
                  label: 'New this term',
                  value: '${asInt(_summary['new_this_term']) ?? 0}',
                  note: 'joined since the term started',
                ),
                DirectorStatCard(
                  label: 'Attendance concerns',
                  value: '$concerns',
                  pill: concerns == 0
                      ? null
                      : const DirectorPill(
                          text: 'below 85%',
                          bgColor: DirectorColors.redBg,
                          textColor: DirectorColors.redText,
                        ),
                  note: 'nobody below 85%',
                ),
                DirectorStatCard(
                  label: 'Average grade',
                  value: percentText(_summary['average_grade']),
                  note: 'all graded work',
                ),
              ],
            ),
            const SizedBox(height: 16),
            DirectorChips<String?>(
              options: [
                (value: null, label: 'All grades'),
                for (final g in _gradeLevels) (value: g, label: g),
              ],
              selected: _grade,
              onSelected: (g) => setState(() => _grade = g),
            ),
            const SizedBox(height: 18),
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DirectorHeading(_grade == null ? 'All students' : '$_grade students'),
                  const SizedBox(height: 16),
                  DirectorTable(
                    columns: const [
                      (label: 'Student', flex: 3),
                      (label: 'Branch', flex: 3),
                      (label: 'Grade level', flex: 2),
                      (label: 'Attendance', flex: 2),
                      (label: 'Avg grade', flex: 2),
                      (label: 'Status', flex: 2),
                    ],
                    emptyMessage: 'No students here yet.',
                    rows: [
                      for (final s in shown)
                        DirectorTableRow(
                          onTap: () => _open('/director/students/detail', arguments: s['id']),
                          [
                            DirectorPerson(textOr(s['name'])),
                            Text(relationName(s['branch']), style: kCellStyle),
                            Text(textOr(s['grade_level']), style: kCellStyle),
                            Text(percentText(s['attendance_rate']), style: kCellStyle),
                            Text(percentText(s['average_grade']), style: kCellStyle),
                            statusPillFor(s['status'] as String?),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
