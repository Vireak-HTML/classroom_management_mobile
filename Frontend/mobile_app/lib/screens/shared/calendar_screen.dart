import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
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
  AppTab get tab => AppTab.calendar;

  static DateTime _plus(DateTime day, int days) => DateTime(day.year, day.month, day.day + days);

  static DateTime _mondayOf(DateTime day) => _plus(day, 1 - day.weekday);

  @override
  Future<VoidCallback> fetch() async {
    final monday = _mondayOf(_day);
    final feed = asMap(
      await Api.instance.get('/calendar', {'start': isoDate(monday), 'end': isoDate(_plus(monday, 6))}),
    );
    return () => _items = asMaps(feed['items']);
  }

  void _goTo(DateTime day) {
    final sameWeek = isSameDay(_mondayOf(day), _mondayOf(_day));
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

  List<Json> _on(DateTime day) => _items.where((i) => i['date'] == isoDate(day)).toList();

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final isToday = isSameDay(_day, today);
    final items = _on(_day);
    final monday = _mondayOf(_day);
    return AppPage(
      title: 'Calendar',
      tab: tab,
      onRefresh: reload,
      fab: AppFab('New event', onPressed: () => open<void>(EventFormScreen(day: _day))),
      children: [
        SectionTitle(
          '${monthNames[_day.month - 1]} ${_day.year}',
          action: Row(
            children: [
              IconButton(
                tooltip: 'Previous week',
                onPressed: () => _goTo(_plus(_day, -7)),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next week',
                onPressed: () => _goTo(_plus(_day, 7)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        AppCard(
          padding: const EdgeInsets.all(6),
          child: Row(
            children: [
              for (final day in [for (var i = 0; i < 7; i++) _plus(monday, i)])
                Expanded(
                  child: _DayButton(
                    day: day,
                    selected: isSameDay(day, _day),
                    busy: loaded && _on(day).isNotEmpty,
                    onTap: () => _goTo(day),
                  ),
                ),
            ],
          ),
        ),
        SectionTitle(
          isToday ? 'Today' : dayText(_day),
          subtitle: isToday && loaded
              ? plural(items.where((i) => i['kind'] == 'class').length, 'class today', 'classes today')
              : null,
          action: isToday ? null : LinkButton('Back to today', onPressed: () => _goTo(today)),
        ),
        ...content(() => [
              if (items.isEmpty) const EmptyNote('Nothing planned for this day.', icon: Icons.event_available_outlined),
              for (final item in items) _itemRow(item),
            ]),
      ],
    );
  }

  /// The time beside a card. The edge of the card has a color, and its first line says what it is.
  Widget _itemRow(Json item) {
    final c = context.colors;
    final due = item['kind'] == 'assignment';
    final (kind, detail, accent) = switch (item['kind']) {
      'class' => (
          'Class',
          joinText([
            item['room'],
            Api.instance.isTeacher ? plural(asInt(item['students_count']) ?? 0, 'student') : item['teacher'],
          ]),
          classColor(item['color']),
        ),
      'assignment' => ('Assignment due', textOr(item['class']), c.danger),
      _ => (eventTypes[item['type']] ?? 'Event', '', c.warningAccent),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Padding(
            padding: const EdgeInsets.only(top: Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(textOr(item['starts_at'], 'All day'), style: context.text.labelMedium),
                if (!due && textOr(item['ends_at']).isNotEmpty)
                  Text(textOr(item['ends_at']), style: context.text.bodySmall!.copyWith(color: c.onSurfaceVariant)),
              ],
            ),
          ),
        ),
        Expanded(
          child: AppCard(
            accent: accent,
            padding: const EdgeInsets.fromLTRB(20, Space.m, Space.l, Space.m),
            onTap: busy ? null : () => _openItem(item),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kind, style: context.text.labelMedium!.copyWith(color: due ? c.danger : c.primaryText)),
                Text(textOr(item['title']), style: context.text.titleMedium),
                if (detail.isNotEmpty) Note(detail),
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
    final isToday = isSameDay(day, DateTime.now());
    final color = selected ? Colors.white : (isToday ? c.primaryText : c.onSurface);
    return Semantics(
      button: true,
      selected: selected,
      label: joinText([dayText(day), if (isToday) 'today', if (busy) 'something planned'], ', '),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? c.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(Corner.s),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.s),
            child: Column(
              spacing: 3,
              children: [
                Text(
                  weekdays[day.weekday - 1],
                  textScaler: TextScaler.noScaling,
                  style: context.text.labelMedium!.copyWith(color: color),
                ),
                Text(
                  '${day.day}',
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                  style: context.text.titleMedium!.copyWith(
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                    color: color,
                  ),
                ),
                CircleAvatar(radius: 2.5, backgroundColor: busy ? color : Colors.transparent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
