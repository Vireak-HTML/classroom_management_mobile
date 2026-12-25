import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import 'attendance_teacher_screen.dart';
import 'class_details_teacher_screen.dart';
import 'class_form_screen.dart';

class MyClassesTeacherScreen extends StatefulWidget {
  const MyClassesTeacherScreen({super.key});

  @override
  State<MyClassesTeacherScreen> createState() => _MyClassesTeacherScreenState();
}

class _MyClassesTeacherScreenState extends State<MyClassesTeacherScreen> with Loads {
  List<Json> _classes = [];
  bool _showArchived = false;

  @override
  AppTab get tab => AppTab.classes;

  @override
  Future<VoidCallback> fetch() async {
    final classes = byStartTime(await Api.instance.get('/classes'));
    return () => _classes = classes;
  }

  static int _students(Json c) => asInt(c['students_count']) ?? 0;

  static bool _isMorning(Json c) => (clockMinutes(c['starts_at']) ?? 0) < 12 * 60;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final active = _classes.where((c) => !asBool(c['is_archived'])).toList();
    final archived = _classes.where((c) => asBool(c['is_archived'])).toList();
    final today = active.where((c) => meetsOn(c, now)).toList();
    final others = active.where((c) => !today.contains(c)).toList();
    return AppPage(
      title: 'My Classes',
      tab: tab,
      onRefresh: reload,
      fab: AppFab('New class', onPressed: () => open<void>(const ClassFormScreen())),
      children: content(() => [
            if (active.isEmpty)
              const EmptyNote(
                'Create your first class. Students join it with a code.',
                title: 'No classes yet',
                icon: Icons.school_outlined,
              ),
            for (final (title, classes) in [
              ('This morning', today.where(_isMorning).toList()),
              ('This afternoon', today.where((c) => !_isMorning(c)).toList()),
            ])
              if (classes.isNotEmpty) ...[
                SectionTitle(
                  title,
                  subtitle: joinText([
                    plural(classes.length, 'class', 'classes'),
                    plural(classes.fold(0, (sum, c) => sum + _students(c)), 'student'),
                  ]),
                ),
                for (final c in classes) _card(c, today: true),
              ],
            if (today.isEmpty && active.isNotEmpty)
              const SectionTitle('No classes today', subtitle: 'Your other classes are below.'),
            if (others.isNotEmpty) ...[
              if (today.isNotEmpty) const SectionTitle('Other classes'),
              for (final c in others) _card(c, today: false),
            ],
            if (archived.isNotEmpty) ...[
              Center(
                child: LinkButton(
                  _showArchived ? 'Hide archived classes' : 'Show archived classes (${archived.length})',
                  onPressed: () => setState(() => _showArchived = !_showArchived),
                ),
              ),
              if (_showArchived)
                for (final c in archived) _card(c, today: false),
            ],
          ]),
    );
  }

  Widget _card(Json c, {required bool today}) {
    final taken = (asInt(c['marked_today_count']) ?? 0) > 0;
    return ClassCard(
      c,
      today: today,
      status: today && taken ? ('${asInt(c['present_today_count']) ?? 0} present', Tone.success) : null,
      detail: textOr(c['room'], textOr(c['subject'])),
      note: plural(_students(c), 'student'),
      action: today && !taken && _students(c) > 0
          ? AppButton(
              'Take attendance',
              compact: true,
              onPressed: () => open<void>(AttendanceTeacherScreen(schoolClass: c)),
            )
          : null,
      onTap: () => open<void>(ClassDetailsTeacherScreen(id: asInt(c['id'])!)),
    );
  }
}
