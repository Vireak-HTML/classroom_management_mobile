import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

String announcementAudience(Map<String, dynamic> a) => switch (a['audience']) {
      'teachers' => 'Teachers',
      'students' => 'Students',
      'parents' => 'Parents',
      _ => a['branch_id'] == null ? 'All branches' : 'Everyone in the branch',
    };

/// "2 h ago" once sent, or the date and time it is planned for.
String announcementTime(Map<String, dynamic> a) {
  if (a['status'] != 'scheduled') return formatRelativeTime((a['sent_at'] ?? a['created_at']) as String?);
  final at = DateTime.tryParse('${a['scheduled_at'] ?? ''}')?.toLocal();
  if (at == null) return 'Not sent';
  return '${formatShortDate(at.toIso8601String())}, '
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
}

class DirectorAnnouncementsScreen extends StatefulWidget {
  const DirectorAnnouncementsScreen({super.key});

  @override
  State<DirectorAnnouncementsScreen> createState() => _DirectorAnnouncementsScreenState();
}

class _DirectorAnnouncementsScreenState extends State<DirectorAnnouncementsScreen> with ApiScreen {
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  String _audience = 'all_branches';
  List<Map<String, dynamic>> _announcements = [];

  List<({String value, String label})> get _audiences => [
    (value: 'all_branches', label: ApiService.instance.isDirector ? 'All branches' : 'Everyone in my branch'),
    (value: 'teachers', label: 'Teachers'),
    (value: 'students', label: 'Students'),
    (value: 'parents', label: 'Parents'),
  ];

  @override
  Future<VoidCallback> fetch() async {
    final announcements = await ApiService.instance.getAnnouncements();
    return () => _announcements = announcements;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  bool get _canSend => ApiService.instance.can('send_announcements');

  bool _isFilledIn() {
    if (_titleController.text.trim().isNotEmpty && _messageController.text.trim().isNotEmpty) return true;
    showMessage(context, 'Enter a title and a message.');
    return false;
  }

  Future<void> _send({DateTime? scheduledAt}) async {
    if (!_isFilledIn()) return;
    Map<String, dynamic>? created;
    await submit(() async {
      created = await ApiService.instance.createAnnouncement({
        'audience': _audience,
        'title': _titleController.text.trim(),
        'message': _messageController.text.trim(),
        if (scheduledAt != null) 'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      });
    });
    if (created != null && mounted) {
      Navigator.of(context).pushReplacementNamed('/director/announcements/sent', arguments: created);
    }
  }

  Future<void> _schedule() async {
    if (!_isFilledIn()) return;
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
    if (!at.isAfter(DateTime.now())) {
      showMessage(context, 'Choose a time in the future.');
      return;
    }
    await _send(scheduledAt: at);
  }

  Future<void> _open(Map<String, dynamic> a) async {
    await Navigator.of(context).pushNamed('/director/announcements/detail', arguments: a['id']);
    if (mounted) load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Announcements',
      title: 'Announcements',
      subtitle: _canSend ? 'Message branches, teachers, students and parents' : 'Messages for you and your branch',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_canSend) ...[
            Expanded(flex: 3, child: _composer()),
            const SizedBox(width: 18),
          ],
          Expanded(flex: 2, child: content(_recent)),
        ],
      ),
    );
  }

  Widget _composer() {
    return DirectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const DirectorHeading('New announcement'),
              DirectorPill(
                text: _audiences.firstWhere((a) => a.value == _audience).label,
                bgColor: DirectorColors.chipBlueBg,
                textColor: DirectorColors.primaryBlue,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Send to', style: TextStyle(fontSize: 12.5, color: DirectorColors.textMuted)),
          const SizedBox(height: 8),
          DirectorChips<String>(
            options: _audiences,
            selected: _audience,
            onSelected: (a) => setState(() => _audience = a),
          ),
          if (_audience == 'parents') ...[
            const SizedBox(height: 8),
            Text(
              'Parents do not have accounts yet, so nobody will receive this.',
              style: kMutedStyle.copyWith(color: DirectorColors.amberText),
            ),
          ],
          const SizedBox(height: 16),
          DirectorTextField(label: 'Title', hint: 'e.g. Parent meeting on Friday', controller: _titleController),
          const SizedBox(height: 14),
          DirectorTextField(
            label: 'Message',
            hint: 'Write your announcement',
            controller: _messageController,
            multiline: true,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              DirectorButton(busy ? 'Sending...' : 'Send now', onPressed: busy ? null : () => _send()),
              const SizedBox(width: 10),
              DirectorButton.soft('Schedule', onPressed: busy ? null : _schedule),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recent() {
    return DirectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DirectorHeading('Recent announcements'),
          const SizedBox(height: 16),
          if (_announcements.isEmpty) const Text('Nothing sent yet.', style: kMutedStyle),
          for (var i = 0; i < _announcements.length; i++) ...[
            if (i > 0) const Divider(height: 22, color: DirectorColors.divider),
            InkWell(
              onTap: () => _open(_announcements[i]),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(textOr(_announcements[i]['title']), style: kCellBoldStyle.copyWith(fontSize: 13.5)),
                        const SizedBox(height: 2),
                        Text(
                          '${announcementAudience(_announcements[i])} · ${announcementTime(_announcements[i])}',
                          style: kMutedStyle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  statusPillFor(_announcements[i]['status'] as String?),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
