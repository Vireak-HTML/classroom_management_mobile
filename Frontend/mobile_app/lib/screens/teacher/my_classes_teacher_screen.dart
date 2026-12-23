import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/main_shell.dart';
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
  int get tab => classesTab;

  @override
  Future<VoidCallback> fetch() async {
    final classes = asMaps(await Api.instance.get('/classes'))
      ..sort((a, b) => (clockMinutes(a['starts_at']) ?? 9999).compareTo(clockMinutes(b['starts_at']) ?? 9999));
    return () => _classes = classes;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final active = _classes.where((c) => !asBool(c['is_archived'])).toList();
    final archived = _classes.where((c) => asBool(c['is_archived'])).toList();
    final today = active.where((c) => meetsOn(c, now)).toList();
    final others = active.where((c) => !today.contains(c)).toList();
    bool isMorning(Json c) => (clockMinutes(c['starts_at']) ?? 0) < 12 * 60;

    return AppPage(
      title: 'ClassMaster',
      logo: Icons.school_outlined,
      onRefresh: reload,
      fab: AppFab(tooltip: 'New class', onPressed: () => open<void>(const ClassFormScreen())),
      children: content(() => [
            if (active.isEmpty)
              const EmptyNote(
                'Tap + to create your first class. Students join it with a code.',
                title: 'No classes yet',
                icon: Icons.school_outlined,
              ),
            for (final (title, classes) in [
              ('Morning session', today.where(isMorning).toList()),
              ('Afternoon session', today.where((c) => !isMorning(c)).toList()),
            ])
              if (classes.isNotEmpty) ...[
                SectionTitle(
                  title,
                  subtitle: '${plural(classes.length, 'class', 'classes')} today · '
                      '${plural(classes.fold(0, (sum, c) => sum + (asInt(c['students_count']) ?? 0)), 'student')}',
                ),
                for (final c in classes) _card(c, today: true),
              ],
            if (today.isEmpty && active.isNotEmpty)
              const SectionTitle('No classes today', subtitle: 'Your other classes are below.'),
            if (others.isNotEmpty) ...[
              const SectionTitle('Other classes'),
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
    final colors = context.colors;
    final time = timeRange(c['starts_at'], c['ends_at']);
    final days = c['repeat_days'] is List ? (c['repeat_days'] as List).join(', ') : '';
    final taken = (asInt(c['marked_today_count']) ?? 0) > 0;
    return AppCard(
      accent: classColor(c['color']),
      onTap: () => open<void>(ClassDetailsTeacherScreen(id: asInt(c['id'])!)),
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (time.isNotEmpty || days.isNotEmpty) ...[
                      Pill(today ? (time.isEmpty ? 'Today' : time) : [days, time].where((t) => t.isNotEmpty).join(' · ')),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      textOr(c['name']),
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: colors.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Note(textOr(c['room'], textOr(c['subject']))),
                  ],
                ),
              ),
              if (today && taken)
                Column(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: colors.successContainer,
                      child: Text(
                        '${asInt(c['present_today_count']) ?? 0}',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: colors.success),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Note('Present'),
                  ],
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: colors.divider),
          ),
          Row(
            children: [
              Expanded(child: Note('${plural(asInt(c['students_count']) ?? 0, 'student')} enrolled')),
              if (today && !taken && (asInt(c['students_count']) ?? 0) > 0)
                AppButton('Start class', compact: true, onPressed: () => open<void>(AttendanceTeacherScreen(schoolClass: c))),
            ],
          ),
        ],
      ),
    );
  }
}
