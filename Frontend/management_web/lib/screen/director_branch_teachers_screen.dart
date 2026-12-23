import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorBranchTeachersScreen extends StatefulWidget {
  const DirectorBranchTeachersScreen({super.key});

  @override
  State<DirectorBranchTeachersScreen> createState() => _DirectorBranchTeachersScreenState();
}

class _DirectorBranchTeachersScreenState extends State<DirectorBranchTeachersScreen>
    with ApiScreen, BranchTabScreen {
  List<Map<String, dynamic>> _teachers = [];

  @override
  Future<VoidCallback> fetchTab(int id) async {
    final teachers = await ApiService.instance.getBranchTeachers(id);
    return () => _teachers = teachers;
  }

  @override
  Widget build(BuildContext context) => DirectorBranchPage(
        tab: 'Teachers',
        branchId: branchId,
        branchName: branchName,
        child: content(
          () => DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DirectorHeading('Teachers in $branchName'),
                const SizedBox(height: 16),
                DirectorTable(
                  columns: const [
                    (label: 'Teacher', flex: 3),
                    (label: 'Subject', flex: 2),
                    (label: 'Classes', flex: 2),
                    (label: 'Attendance', flex: 2),
                    (label: 'Status', flex: 2),
                  ],
                  emptyMessage: 'No teachers in this branch yet.',
                  rows: [
                    for (final t in _teachers)
                      DirectorTableRow(
                        onTap: () => Navigator.of(context)
                            .pushNamed('/director/staff/profile', arguments: t['id']),
                        [
                          DirectorPerson(textOr(t['name'])),
                          Text(textOr(t['subject']), style: kCellStyle),
                          Text('${asInt(t['classes_count']) ?? 0}', style: kCellStyle),
                          Text(percentText(t['attendance_rate']), style: kCellStyle),
                          statusPillFor(asBool(t['on_leave']) ? 'on_leave' : 'active'),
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
