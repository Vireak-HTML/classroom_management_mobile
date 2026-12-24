import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/chips.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/states.dart';
import '../../widgets/stats.dart';
import '../settings/settings_api.dart';
import 'students_api.dart';
import 'students_table.dart';

class StudentsScreen extends StatefulWidget {
  /// Only shows this grade level.
  final String? grade;

  const StudentsScreen({super.key, this.grade});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> with ApiScreen {
  List<Map<String, dynamic>> _students = [];
  Map<String, dynamic> _summary = {};
  List<String> _gradeLevels = [];

  @override
  Widget get skeleton => const AppLoading(stats: 4);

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

  String get _subtitle {
    if (!ready) return 'Everyone enrolled in your school';
    final count = plural(_students.length, 'student');
    if (!ApiService.instance.isDirector) return '$count in ${ApiService.instance.branchLabel}';
    final branches = _students.map((s) => s['branch_id']).nonNulls.toSet().length;
    return '$count across ${plural(branches, 'branch', 'branches')}';
  }

  @override
  Widget build(BuildContext context) {
    final grade = widget.grade;
    final concerns = asInt(_summary['attendance_concerns']) ?? 0;
    return AppPage(
      title: 'Students',
      subtitle: _subtitle,
      actions: [
        if (ApiService.instance.can('manage_students_enrollment'))
          AppButton(
            'Add student',
            icon: Icons.add_rounded,
            onPressed: () => context.openInSection('/director/students/add'),
          ),
      ],
      child: content(
        () => AppStack(
          children: [
            AppGrid(
              children: [
                StatCard(label: 'Enrolled', value: '${asInt(_summary['enrolled']) ?? 0}', note: 'students'),
                StatCard(
                  label: 'New this term',
                  value: '${asInt(_summary['new_this_term']) ?? 0}',
                  note: 'joined since the term started',
                ),
                StatCard(
                  label: 'Attendance concerns',
                  value: '$concerns',
                  pill: concerns == 0 ? null : const AppPill('below 85%', tone: Tone.danger),
                  note: concerns == 0 ? 'nobody below 85%' : null,
                ),
                StatCard(
                  label: 'Average grade',
                  value: percentText(_summary['average_grade']),
                  note: 'all graded work',
                ),
              ],
            ),
            AppChips<String?>(
              options: [
                (value: null, label: 'All grades'),
                for (final g in _gradeLevels) (value: g, label: g),
              ],
              selected: grade,
              onSelected: (g) => context.setFilter('grade', g),
            ),
            AppSection(
              title: grade == null ? 'All students' : '$grade students',
              child: StudentsTable(
                // A new filter starts at the first rows again.
                key: ValueKey(grade),
                [
                  for (final s in _students)
                    if (grade == null || s['grade_level'] == grade) s,
                ],
                empty: 'No students here yet.',
                onOpen: (id) => context.openInSection('/director/students/$id'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
