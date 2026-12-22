import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_announcements_screen.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorAnnouncementDetailScreen extends StatefulWidget {
  const DirectorAnnouncementDetailScreen({super.key});

  @override
  State<DirectorAnnouncementDetailScreen> createState() => _DirectorAnnouncementDetailScreenState();
}

class _DirectorAnnouncementDetailScreenState extends State<DirectorAnnouncementDetailScreen> with ApiScreen {
  Map<String, dynamic> _announcement = {};

  /// Branch Managers can only change announcements that belong to their own branch.
  bool get _canManage {
    final api = ApiService.instance;
    final branchId = asInt(_announcement['branch_id']);
    return _announcement.isNotEmpty &&
        (api.isDirector || (api.can('send_announcements') && branchId != null && branchId == asInt(api.currentUser?['branch_id'])));
  }

  @override
  Future<VoidCallback> fetch() async {
    final id = routeId(context);
    if (id == null) throw const ApiException(404, 'Open an announcement from the Announcements page first.');
    final api = ApiService.instance;
    final announcement = await api.getAnnouncement(id);
    // A manager reading the Director's announcement counts as read.
    if (!api.isDirector && asInt(announcement['created_by']) != asInt(api.currentUser?['id'])) {
      api.markAnnouncementRead(id).ignore();
    }
    return () => _announcement = announcement;
  }

  Future<void> _resend() async {
    await submit(() async {
      final count = await ApiService.instance.resendAnnouncement(asInt(_announcement['id'])!);
      if (mounted) showMessage(context, 'Sent to ${plural(count, 'person', 'people')}.');
    });
    if (mounted) load(quiet: true);
  }

  Future<void> _delete() async {
    final confirmed = await confirmAction(
      context,
      title: 'Delete this announcement?',
      message: '"${textOr(_announcement['title'])}" will be removed for everyone. This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed) return;
    final deleted = await submit(
      () => ApiService.instance.deleteAnnouncement(asInt(_announcement['id'])!),
      success: 'Announcement deleted.',
    );
    if (deleted && mounted) closeForm(context, '/director/announcements');
  }

  @override
  Widget build(BuildContext context) {
    final a = _announcement;
    final scheduled = a['status'] == 'scheduled';
    return DirectorShell(
      activeNav: 'Announcements',
      title: a.isEmpty ? 'Announcement' : textOr(a['title']),
      subtitle: a.isEmpty
          ? 'Announcements / Details'
          : scheduled
              ? 'Planned for ${announcementTime(a)} · ${announcementAudience(a)}'
              : 'Sent to ${announcementAudience(a)} · ${announcementTime(a)}',
      headerAction: !_canManage
          ? null
          : Row(
              children: [
                DirectorButton.soft(scheduled ? 'Send now' : 'Send again', onPressed: busy ? null : _resend),
                const SizedBox(width: 8),
                DirectorButton.danger('Delete', onPressed: busy ? null : _delete),
              ],
            ),
      child: content(() {
        final delivery = asMap(a['delivery']);
        final delivered = asInt(delivery['delivered']) ?? 0;
        Widget bar(String label, String key, Color color) {
          final count = asInt(delivery[key]) ?? 0;
          return DirectorBarRow(
            label: label,
            labelWidth: 72,
            progress: delivered == 0 ? 0 : count / delivered,
            value: '$count',
            color: color,
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: DirectorCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DirectorHeading('Message'),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: Text(textOr(a['message']), style: kCellStyle.copyWith(fontSize: 14, height: 1.5)),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: DirectorCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DirectorHeading('Delivery'),
                    const SizedBox(height: 16),
                    if (scheduled)
                      const Text(
                        'Not sent yet. Scheduled announcements do not go out by themselves yet, '
                        'so choose "Send now" when it is time.',
                        style: kMutedStyle,
                      )
                    else ...[
                      bar('Delivered', 'delivered', DirectorColors.primaryBlue),
                      bar('Read', 'read', DirectorColors.greenText),
                      bar('Not read', 'not_read', const Color(0xFFB45309)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
