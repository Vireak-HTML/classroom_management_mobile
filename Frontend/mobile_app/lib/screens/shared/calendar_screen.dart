import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/main_shell.dart';
import '../../widgets/ui.dart';
import '../student/class_details_student_screen.dart';
import '../student/submit_work_screen.dart';
import '../teacher/class_details_teacher_screen.dart';
import '../teacher/submissions_teacher_screen.dart';
import 'event_form_screen.dart';

/// Classes, assignments that are due, and the person's own events, one day at a time.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> with Loads, Busy {
  DateTime _day = DateUtils.dateOnly(DateTime.now());
  List<Json> _items = [];

  @override
  int get tab => calendarTab;

  DateTime get _monday => DateTime(_day.year, _day.month, _day.day - _day.weekday + 1);

  static DateTime _plus(DateTime day, int days) => DateTime(day.year, day.month, day.day + days);

  @override
  Future<VoidCallback> fetch() async {
    final feed = asMap(
      await Api.instance.get('/calendar', {'start': isoDate(_monday), 'end': isoDate(_plus(_monday, 6))}),
    );
    return () => _items = asMaps(feed['items']);
  }

  void _goTo(DateTime day) {
    final sameWeek = isSameDay(DateTime(day.year, day.month, day.day - day.weekday + 1), _monday);
    setState(() {
      _day = day;
      if (!sameWeek) loaded = false;
    });
    if (!sameWeek) reload();
  }

  Future<void> _openItem(Json item) async {
    final id = asInt(item['id'])!;
    final teacher = Api.instance.isTeacher;
    switch (item['kind']) {
      case 'class':
        await open<void>(teacher ? ClassDetailsTeacherScreen(id: id) : ClassDetailsStudentScreen(id: id));
      case 'assignment':
        await open<void>(
          teacher
              ? SubmissionsTeacherScreen(id: id, schoolClass: {'name': item['class']})
              : SubmitWorkScreen(id: id, className: textOr(item['class'])),
        );
      default:
        final sure = await confirm(
          context,
          title: textOr(item['title']),
          message: 'Delete this event? If it repeats, every date is deleted.',
          action: 'Delete',
          cancel: 'Keep it',
        );
        if (sure && await run(() => Api.instance.delete('/calendar-events/$id'))) await reload(quiet: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = DateTime.now();
    final items = _items.where((i) => i['date'] == isoDate(_day)).toList();
    return AppPage(
      title: 'Calendar',
      logo: Icons.calendar_month_outlined,
      onRefresh: reload,
      fab: AppFab(tooltip: 'New event', onPressed: () => open<void>(EventFormScreen(day: _day))),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${monthNames[_day.month - 1]} ${_day.year}',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: c.onSurface),
                  ),
                  if (isSameDay(_day, today))
                    Note(plural(items.where((i) => i['kind'] == 'class').length, 'class today', 'classes today'))
                  else
                    LinkButton('Back to today', onPressed: () => _goTo(DateUtils.dateOnly(today))),
                ],
              ),
            ),
            CircleButton(icon: Icons.chevron_left, tooltip: 'Previous week', onPressed: () => _goTo(_plus(_day, -7))),
            const SizedBox(width: 8),
            CircleButton(icon: Icons.chevron_right, tooltip: 'Next week', onPressed: () => _goTo(_plus(_day, 7))),
          ],
        ),
        AppCard(
          padding: const EdgeInsets.all(6),
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _DayButton(
                    day: _plus(_monday, i),
                    selected: isSameDay(_plus(_monday, i), _day),
                    busy: loaded && _items.any((item) => item['date'] == isoDate(_plus(_monday, i))),
                    onTap: () => _goTo(_plus(_monday, i)),
                  ),
                ),
            ],
          ),
        ),
        SectionLabel(isSameDay(_day, today) ? 'Today' : dayText(_day)),
        ...content(() => [
              if (items.isEmpty) const EmptyNote('Nothing planned for this day.', icon: Icons.event_available_outlined),
              for (final item in items) _itemRow(item),
            ]),
      ],
    );
  }

  Widget _itemRow(Json item) {
    final c = context.colors;
    final due = item['kind'] == 'assignment';
    final (label, detail) = switch (item['kind']) {
      'class' => (
          textOr(item['room'], 'Class'),
          Api.instance.isTeacher ? plural(asInt(item['students_count']) ?? 0, 'student') : textOr(item['teacher']),
        ),
      'assignment' => (textOr(item['class']), 'Assignment due'),
      _ => (eventTypes[item['type']] ?? 'Event', ''),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  textOr(item['starts_at'], 'All day'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: due ? c.danger : c.onSurface),
                ),
                const SizedBox(height: 4),
                Text(
                  due ? 'Due' : textOr(item['ends_at']),
                  style: TextStyle(fontSize: 12, color: due ? c.danger : c.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: AppCard(
            color: due ? c.dangerContainer : null,
            accent: due ? null : (item['kind'] == 'class' ? classColor(item['color']) : c.warningAccent),
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
            onTap: busy ? null : () => _openItem(item),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: due ? c.danger : c.primaryText),
                ),
                const SizedBox(height: 4),
                Text(
                  textOr(item['title']),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: due ? c.danger : c.onSurface),
                ),
                if (detail.isNotEmpty) ...[const SizedBox(height: 4), Note(detail)],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({required this.day, required this.selected, required this.busy, required this.onTap});

  final DateTime day;
  final bool selected;

  /// Something is planned, shown as a dot.
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected ? Colors.white : c.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: dayText(day),
      excludeSemantics: true,
      child: Material(
        color: selected ? c.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Column(
              children: [
                Text(
                  weekdays[day.weekday - 1].toUpperCase(),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: color),
                ),
                const SizedBox(height: 3),
                Text(
                  '${day.day}',
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: isSameDay(day, DateTime.now()) ? FontWeight.w700 : FontWeight.w400,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                CircleAvatar(
                  radius: 2.5,
                  backgroundColor: busy ? (selected ? Colors.white : c.primaryText) : Colors.transparent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
