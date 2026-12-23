import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorBranchStudentsScreen extends StatefulWidget {
  const DirectorBranchStudentsScreen({super.key});

  @override
  State<DirectorBranchStudentsScreen> createState() => _DirectorBranchStudentsScreenState();
}

class _DirectorBranchStudentsScreenState extends State<DirectorBranchStudentsScreen>
    with ApiScreen, BranchTabScreen {
  List<Map<String, dynamic>> _students = [];

  @override
  Future<VoidCallback> fetchTab(int id) async {
    final students = await ApiService.instance.getBranchStudents(id);
    return () => _students = students;
  }

  @override
  Widget build(BuildContext context) => DirectorBranchPage(
        tab: 'Students',
        branchId: branchId,
        branchName: branchName,
        child: content(
          () => DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DirectorHeading('Students in $branchName'),
                const SizedBox(height: 16),
                DirectorTable(
                  columns: const [
                    (label: 'Student', flex: 3),
                    (label: 'Grade level', flex: 2),
                    (label: 'Attendance', flex: 2),
                    (label: 'Avg grade', flex: 2),
                    (label: 'Status', flex: 2),
                  ],
                  emptyMessage: 'No students in this branch yet.',
                  rows: [
                    for (final s in _students)
                      DirectorTableRow(
                        onTap: () => Navigator.of(context)
                            .pushNamed('/director/students/detail', arguments: s['id']),
                        [
                          DirectorPerson(textOr(s['name'])),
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
        ),
      );
}
