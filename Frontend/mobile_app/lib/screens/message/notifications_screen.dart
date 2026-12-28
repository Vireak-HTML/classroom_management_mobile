import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import '../shared/announcement_screen.dart';
import '../student/class_details_student_screen.dart';
import '../student/submit_work_screen.dart';

/// The screen that shows what a notification is about, or null when there is nothing more to see.
Widget? screenAbout(Json data) {
  final announcement = asInt(data['announcement_id']);
  final assignment = asInt(data['assignment_id']);
  final schoolClass = asInt(data['school_class_id']);
  if (announcement != null) return AnnouncementScreen(id: announcement);
  if (Api.instance.isTeacher) return null;
  if (assignment != null) return SubmitWorkScreen(id: assignment, className: '');
  if (schoolClass != null) return ClassDetailsStudentScreen(id: schoolClass);
  return null;
}

enum _Kind { all, assignments, attendance, news }

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> with Loads {
  List<Json> _items = [];
  _Kind _kind = _Kind.all;

  @override
  Future<VoidCallback> fetch() async {
    final items = asMaps(await Api.instance.get('/notifications'));
    return () {
      _items = items;
      unread.update(notifications: items);
    };
  }

  static _Kind _kindOf(Json n) => switch ('${n['type']}') {
        'attendance' || 'low_attendance' => _Kind.attendance,
        'grade' || 'assignment' || 'assignment_missing' || 'assignment_reminder' => _Kind.assignments,
        _ => _Kind.news,
      };

  Future<void> _open(Json n) async {
    if (n['read_at'] == null) {
      setState(() => n['read_at'] = DateTime.now().toIso8601String());
      unawaited(Api.instance.post('/notifications/${n['id']}/read').then((_) {}, onError: (_) {}));
    }
    final screen = screenAbout(asMap(n['data']));
    if (screen != null) await open<void>(screen);
  }

  @override
  bool onNews(Json about) {
    if (about['type'] == 'message') return false;
    reload(quiet: true);
    return ModalRoute.of(context)?.isCurrent ?? false;
  }

  Future<void> _readAll() async {
    try {
      await Api.instance.post('/notifications/read-all');
      await reload(quiet: true);
    } on Exception catch (e) {
      if (mounted) showMessage(context, describeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _items.where((n) => _kind == _Kind.all || _kindOf(n) == _kind).toList();
    final now = DateTime.now();
    bool isToday(Json n) => isSameDay(parseTime(n['created_at']) ?? now, now);
    return AppPage(
      title: 'Notifications',
      onRefresh: reload,
      actions: [
        IconButton(
          icon: const Icon(Icons.done_all),
          tooltip: 'Mark all as read',
          onPressed: _items.any((n) => n['read_at'] == null) ? _readAll : null,
        ),
      ],
      children: content(() => [
            FilterPills(
              options: const {
                _Kind.all: 'All',
                _Kind.assignments: 'Assignments',
                _Kind.attendance: 'Attendance',
                _Kind.news: 'News',
              },
              value: _kind,
              onChanged: (k) => setState(() => _kind = k),
            ),
            if (shown.isEmpty)
              const EmptyNote('News about your classes appears here.', title: 'Nothing yet', icon: Icons.notifications_none),
            for (final (label, items) in [
              ('Today', shown.where(isToday).toList()),
              ('Earlier', shown.where((n) => !isToday(n)).toList()),
            ])
              if (items.isNotEmpty) ...[
                SectionTitle(label),
                ListCard(children: [for (final n in items) _row(n)]),
              ],
          ]),
    );
  }

  Widget _row(Json n) {
    final (icon, tone) = switch (_kindOf(n)) {
      _Kind.assignments => (Icons.assignment_outlined, Tone.info),
      _Kind.attendance => (Icons.how_to_reg_outlined, Tone.success),
      _ => (Icons.campaign_outlined, Tone.warning),
    };
    return RowTile(
      leading: SquareBadge(tone: tone, child: Icon(icon)),
      title: textOr(n['title']),
      subtitle: joinText([n['body'], agoText(n['created_at'])], '\n'),
      trailing: Semantics(
        label: n['read_at'] == null ? 'Unread' : null,
        child: CircleAvatar(radius: 4.5, backgroundColor: n['read_at'] == null ? context.colors.primary : Colors.transparent),
      ),
      onTap: () => _open(n),
    );
  }
}
