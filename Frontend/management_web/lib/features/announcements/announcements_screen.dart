import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/chips.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import 'announcements_api.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> with ApiScreen {
  final _title = TextEditingController();
  final _message = TextEditingController();
  String _audience = 'all_branches';
  List<Map<String, dynamic>> _announcements = [];

  bool get _canSend => ApiService.instance.can('send_announcements');

  @override
  Future<VoidCallback> fetch() async {
    final announcements = await ApiService.instance.getAnnouncements();
    return () => _announcements = announcements;
  }

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send({DateTime? scheduledAt}) async {
    Map<String, dynamic> created = {};
    final sent = await submit(() async {
      created = await ApiService.instance.createAnnouncement({
        'audience': _audience,
        'title': _title.text.trim(),
        'message': _message.text.trim(),
        'scheduled_at': ?scheduledAt?.toUtc().toIso8601String(),
      });
    });
    if (!sent || !mounted) return;
    // This page stays open below the next one, ready for another announcement.
    _title.clear();
    _message.clear();
    showMessage(context, scheduledAt == null ? 'Announcement sent.' : 'Announcement saved.');
    _open(created);
  }

  Future<void> _schedule() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null || !mounted) return;
    final at = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!at.isAfter(DateTime.now())) return showMessage(context, 'Choose a time in the future.');
    await _send(scheduledAt: at);
  }

  void _open(Map<String, dynamic> a) => context.openInSection('/director/announcements/${a['id']}');

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Announcements',
        subtitle: _canSend ? 'Message branches, teachers, students and parents' : 'Messages for you and your branch',
        child: AppSplit(
          flex: _canSend ? const [3, 2] : null,
          minWidth: 300,
          children: [if (_canSend) _composer(), content(_recent)],
        ),
      );

  Widget _composer() => AppSection(
        title: 'New announcement',
        child: AppForm(
          action: 'Send now',
          alternative: (label: 'Schedule', onSubmit: _schedule),
          busy: busy,
          onSubmit: _send,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FieldLabel('Send to'),
                AppChips<String>(
                  options: [
                    (
                      value: 'all_branches',
                      label: ApiService.instance.isDirector ? 'All branches' : 'Everyone in my branch',
                    ),
                    (value: 'teachers', label: 'Teachers'),
                    (value: 'students', label: 'Students'),
                    (value: 'parents', label: 'Parents'),
                  ],
                  selected: _audience,
                  onSelected: (a) => setState(() => _audience = a),
                ),
                if (_audience == 'parents')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Parents do not have accounts yet, so nobody will receive this.',
                      style: AppText.muted.copyWith(color: AppColors.warning),
                    ),
                  ),
              ],
            ),
            AppTextField(
              label: 'Title',
              hint: 'e.g. Parent meeting on Friday',
              controller: _title,
              required: true,
            ),
            AppTextField(
              label: 'Message',
              hint: 'Write your announcement',
              controller: _message,
              required: true,
              multiline: true,
            ),
          ],
        ),
      );

  Widget _recent() => AppSection(
        title: 'Recent announcements',
        child: AppList(
          empty: 'Nothing sent yet.',
          children: [
            for (final a in _announcements)
              AppListRow(
                title: textOr(a['title']),
                subtitle: '${announcementAudience(a)} · ${announcementTime(a)}',
                trailing: StatusPill(a['status'] as String?),
                onTap: () => _open(a),
              ),
          ],
        ),
      );
}
