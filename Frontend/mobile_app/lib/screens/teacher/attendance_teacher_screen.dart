import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';

const _statuses = {
  'present': ('Present', Tone.success),
  'late': ('Late', Tone.warning),
  'absent': ('Absent', Tone.danger),
};

/// Marks one day. Everybody starts as present, so only the exceptions need a tap.
class AttendanceTeacherScreen extends StatefulWidget {
  const AttendanceTeacherScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<AttendanceTeacherScreen> createState() => _AttendanceTeacherScreenState();
}

class _AttendanceTeacherScreenState extends State<AttendanceTeacherScreen> with Loads, Busy {
  DateTime _day = DateTime.now();
  List<Json> _students = [];
  Map<int, String> _marks = {};
  bool _alreadyTaken = false;

  /// Whether there are marks that aren't saved yet.
  bool _changed = false;
  String _search = '';

  String get _path => '/classes/${widget.schoolClass['id']}';

  @override
  Future<VoidCallback> fetch() async {
    final [roster, attendance] = await Future.wait([
      Api.instance.get('$_path/students'),
      Api.instance.get('$_path/attendance', {'date': isoDate(_day)}),
    ]);
    final students = asMaps(asMap(roster)['students']);
    final records = {for (final r in asMaps(asMap(attendance)['records'])) asInt(r['student_id']): '${r['status']}'};
    return () {
      _students = students;
      _alreadyTaken = records.isNotEmpty;
      _marks = {for (final s in students) asInt(s['id'])!: records[asInt(s['id'])] ?? 'present'};
      _changed = false;
    };
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final day = await showDatePicker(context: context, initialDate: _day, firstDate: DateTime(now.year - 1), lastDate: now);
    if (day == null || !mounted || isSameDay(day, _day)) return;
    if (_changed && !await confirmDiscard(context) || !mounted) return;
    setState(() {
      _day = day;
      loaded = false;
    });
    await reload();
  }

  void _mark(int student, String status) => setState(() {
        _marks[student] = status;
        _changed = true;
      });

  /// A tap on a student goes on to the next answer.
  void _markNext(int student) {
    final all = _statuses.keys.toList();
    _mark(student, all[(all.indexOf(_marks[student]!) + 1) % all.length]);
  }

  Future<void> _submit() async {
    final ok = await run(
      () => Api.instance.post('$_path/attendance', {
        'attendance_date': isoDate(_day),
        'records': [for (final e in _marks.entries) {'student_id': e.key, 'status': e.value}],
      }),
    );
    if (ok && mounted) popWith(context, _alreadyTaken ? 'Attendance updated.' : 'Attendance submitted.');
  }

  @override
  Widget build(BuildContext context) {
    final shown = _students.where((s) => matches(_search, [s['name'], s['student_code']])).toList();
    return LeaveGuard(
      active: _changed,
      // Can't be pulled down, because that would drop marks that aren't saved yet.
      child: AppPage(
        title: 'Attendance',
        subtitle: textOr(widget.schoolClass['name']),
        bottom: loaded && _students.isNotEmpty
            ? AppButton(_alreadyTaken ? 'Update attendance' : 'Submit attendance', busy: busy, onPressed: _submit)
            : null,
        children: [
          SectionTitle(
            isSameDay(_day, DateTime.now()) ? 'Today' : dayText(_day),
            subtitle: isSameDay(_day, DateTime.now()) ? dayText(_day) : null,
            action: LinkButton('Change day', icon: Icons.calendar_today_outlined, onPressed: _pickDay),
          ),
          ...content(() => [
                if (_students.isEmpty)
                  const EmptyNote('Add students to this class first.', title: 'No students yet', icon: Icons.people_outline)
                else ...[
                  EvenRow(
                    children: [
                      for (final MapEntry(key: status, value: (label, tone)) in _statuses.entries)
                        StatTile(
                          value: '${_marks.values.where((m) => m == status).length}',
                          label: label,
                          tone: tone,
                          filled: true,
                        ),
                    ],
                  ),
                  SearchField(hint: 'Find a student', onChanged: (v) => setState(() => _search = v)),
                  if (shown.isEmpty)
                    const Note('No student matches.', center: true)
                  else
                    ListCard(children: [for (final s in shown) _row(s, asInt(s['id'])!)]),
                ],
              ]),
        ],
      ),
    );
  }

  Widget _row(Json student, int id) => PersonTile(
        student,
        subtitle: StudentTile.idText(student),
        end: LetterChoice(
          about: textOr(student['name'], 'Student'),
          options: _statuses,
          value: _marks[id]!,
          onChanged: (status) => _mark(id, status),
        ),
        onTap: () => _markNext(id),
      );
}
