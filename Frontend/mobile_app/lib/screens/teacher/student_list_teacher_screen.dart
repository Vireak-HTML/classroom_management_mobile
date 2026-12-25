import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import 'add_students_teacher_screen.dart';
import 'student_detail_teacher_screen.dart';

class StudentListTeacherScreen extends StatefulWidget {
  const StudentListTeacherScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<StudentListTeacherScreen> createState() => _StudentListTeacherScreenState();
}

class _StudentListTeacherScreenState extends State<StudentListTeacherScreen> with Loads {
  List<Json> _students = [];
  bool _attentionOnly = false;
  String _search = '';

  @override
  Future<VoidCallback> fetch() async {
    final data = asMap(await Api.instance.get('/classes/${widget.schoolClass['id']}/students'));
    return () => _students = asMaps(data['students']);
  }

  static bool _needsAttention(Json s) => s['status'] == 'at_risk' || StudentTile.missingWork(s) > 0;

  @override
  Widget build(BuildContext context) {
    final shown = _students
        .where((s) => (!_attentionOnly || _needsAttention(s)) && matches(_search, [s['name'], s['student_code']]))
        .toList();
    return AppPage(
      title: 'Student Directory',
      subtitle: textOr(widget.schoolClass['name']),
      onRefresh: reload,
      fab: AppFab(
        'Add students',
        onPressed: () => open<void>(AddStudentsTeacherScreen(schoolClass: widget.schoolClass)),
      ),
      children: content(() => [
            if (_students.isEmpty)
              const EmptyNote(
                'Share the join code or invite students by email.',
                title: 'No students yet',
                icon: Icons.people_outline,
              )
            else ...[
              SearchField(hint: 'Search students', onChanged: (v) => setState(() => _search = v)),
              FilterPills(
                options: {
                  false: 'All ${_students.length}',
                  true: 'Needs attention ${_students.where(_needsAttention).length}',
                },
                value: _attentionOnly,
                onChanged: (v) => setState(() => _attentionOnly = v),
              ),
              if (shown.isEmpty)
                const Note('No student matches.', center: true)
              else
                ListCard(
                  children: [
                    for (final s in shown)
                      StudentTile(
                        s,
                        detail: 'Grade ${percentText(s['average_grade'])} · Attendance ${percentText(s['attendance_rate'])}',
                        onTap: () => open<void>(
                          StudentDetailTeacherScreen(schoolClass: widget.schoolClass, studentId: asInt(s['id'])!),
                        ),
                      ),
                  ],
                ),
            ],
          ]),
    );
  }
}
