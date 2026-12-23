import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';

const _statuses = ['present', 'late', 'absent'];
const _labels = {'present': 'Present', 'late': 'Late', 'absent': 'Absent'};
const _tones = {'present': Tone.success, 'late': Tone.warning, 'absent': Tone.danger};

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
  bool _submitted = false;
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
    };
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final day = await showDatePicker(context: context, initialDate: _day, firstDate: DateTime(now.year - 1), lastDate: now);
    if (day == null || !mounted) return;
    setState(() {
      _day = day;
      loaded = false;
    });
    await reload();
  }

  Future<void> _submit() async {
    final ok = await run(
      () => Api.instance.post('$_path/attendance', {
        'attendance_date': isoDate(_day),
        'records': [for (final e in _marks.entries) {'student_id': e.key, 'status': e.value}],
      }),
    );
    if (ok && mounted) setState(() => _submitted = _alreadyTaken = true);
  }

  Widget _counts() => EvenRow(
        children: [
          for (final status in _statuses)
            StatTile(value: '${_marks.values.where((m) => m == status).length}', label: _labels[status]!, tone: _tones[status]),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final day = '${dayText(_day)}, ${_day.year}';
    if (_submitted) {
      return AppPage(
        title: 'Attendance',
        bottom: Row(
          children: [
            Expanded(
              child: AppButton('Edit attendance', secondary: true, onPressed: () => setState(() => _submitted = false)),
            ),
            const SizedBox(width: 12),
            Expanded(child: AppButton('Back to class', onPressed: () => Navigator.pop(context))),
          ],
        ),
        children: [
          const SizedBox(height: 80),
          EmptyNote(
            '${widget.schoolClass['name']} · $day',
            title: 'Attendance submitted',
            icon: Icons.check,
          ),
          _counts(),
        ],
      );
    }

    final search = _search.toLowerCase();
    final shown = _students.where((s) => '${s['name']} ${s['student_code']}'.toLowerCase().contains(search)).toList();
    return AppPage(
      title: 'Attendance',
      onRefresh: null, // a pull-down would drop marks that aren't saved yet
      bottom: loaded && _students.isNotEmpty
          ? AppButton(_alreadyTaken ? 'Update attendance' : 'Submit attendance', busy: busy, onPressed: _submit)
          : null,
      children: [
        SectionTitle(
          isSameDay(_day, DateTime.now()) ? "Today's attendance" : 'Attendance',
          action: ActionChip(
            label: Text(day),
            tooltip: 'Choose another day',
            onPressed: _pickDay,
            side: BorderSide.none,
            shape: const StadiumBorder(),
            backgroundColor: context.colors.primaryContainer,
            labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: context.colors.primaryText),
          ),
        ),
        ...content(() => [
              if (_students.isEmpty)
                const EmptyNote('Add students to this class first.', title: 'No students yet', icon: Icons.people_outline)
              else ...[
                _counts(),
                SearchField(hint: 'Find a student', onChanged: (v) => setState(() => _search = v)),
                const Note('Tap a student to switch between present, late and absent.'),
                if (shown.isEmpty)
                  const Note('No student matches your search.', center: true)
                else
                  ListCard(
                    children: [
                      for (final s in shown)
                        RowTile(
                          leading: Avatar(name: s['name'], url: s['avatar_url'], size: 38),
                          title: textOr(s['name']),
                          subtitle: 'ID: ${textOr(s['student_code'], '–')}',
                          trailing: Pill(_labels[_marks[asInt(s['id'])]]!, tone: _tones[_marks[asInt(s['id'])]]!),
                          onTap: () => setState(() {
                            final id = asInt(s['id'])!;
                            _marks[id] = _statuses[(_statuses.indexOf(_marks[id]!) + 1) % _statuses.length];
                          }),
                        ),
                    ],
                  ),
              ],
            ]),
      ],
    );
  }
}
