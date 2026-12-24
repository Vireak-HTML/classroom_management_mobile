import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../../widgets/table.dart';

/// The students of the school, or of one branch without the branch column.
class StudentsTable extends StatelessWidget {
  final List<Map<String, dynamic>> students;
  final bool withBranch;
  final String empty;
  final ValueChanged<int> onOpen;

  const StudentsTable(
    this.students, {
    super.key,
    this.withBranch = true,
    required this.empty,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) => AppTable(
        caption: 'Students',
        columns: [
          const AppColumn('Student', flex: 4),
          if (withBranch) const AppColumn('Branch', flex: 3),
          const AppColumn('Grade level'),
          const AppColumn('Attendance', number: true),
          const AppColumn('Average', number: true),
          const AppColumn('Status'),
        ],
        empty: empty,
        rows: [
          for (final s in students)
            AppRow(
              onTap: () => onOpen(asInt(s['id'])!),
              [
                PersonName(textOr(s['name'])),
                if (withBranch) relationName(s['branch']),
                textOr(s['grade_level']),
                percentText(s['attendance_rate']),
                percentText(s['average_grade']),
                StatusPill(s['status'] as String?),
              ],
            ),
        ],
      );
}
