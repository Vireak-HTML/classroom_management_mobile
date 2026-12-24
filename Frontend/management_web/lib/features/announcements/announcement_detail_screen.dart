import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/stats.dart';
import 'announcements_api.dart';

class AnnouncementDetailScreen extends StatefulWidget {
  final int announcementId;

  const AnnouncementDetailScreen({super.key, required this.announcementId});

  @override
  State<AnnouncementDetailScreen> createState() => _AnnouncementDetailScreenState();
}

class _AnnouncementDetailScreenState extends State<AnnouncementDetailScreen> with ApiScreen {
  Map<String, dynamic> _announcement = {};

  /// Branch Managers can only change announcements that belong to their own branch.
  bool get _canManage {
    final api = ApiService.instance;
    final branchId = asInt(_announcement['branch_id']);
    if (_announcement.isEmpty) return false;
    return api.isDirector ||
        (api.can('send_announcements') && branchId != null && branchId == asInt(api.currentUser?['branch_id']));
  }

  bool get _scheduled => _announcement['status'] == 'scheduled';

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final announcement = await api.getAnnouncement(widget.announcementId);
    // A manager reading the Director's announcement counts as read.
    if (!api.isDirector && asInt(announcement['created_by']) != asInt(api.currentUser?['id'])) {
      api.markAnnouncementRead(widget.announcementId).ignore();
    }
    return () => _announcement = announcement;
  }

  void _resend() => submit(() async {
        final count = await ApiService.instance.resendAnnouncement(widget.announcementId);
        if (mounted) showMessage(context, 'Sent to ${plural(count, 'person', 'people')}.');
      }, reload: true);

  Future<void> _delete() async {
    final confirmed = await confirmAction(
      context,
      title: 'Delete this announcement?',
      message: '"${textOr(_announcement['title'])}" will be removed for everyone. This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed) return;
    final deleted = await submit(
      () => ApiService.instance.deleteAnnouncement(widget.announcementId),
      success: 'Announcement deleted.',
    );
    if (deleted && mounted) context.leaveForm('/director/announcements');
  }

  @override
  Widget build(BuildContext context) {
    final a = _announcement;
    return AppPage(
      title: textOr(a['title'], 'Announcement'),
      subtitle: a.isEmpty
          ? null
          : _scheduled
              ? 'Planned for ${announcementTime(a)} · ${announcementAudience(a)}'
              : 'Sent to ${announcementAudience(a)} · ${announcementTime(a)}',
      parents: const [(label: 'Announcements', path: '/director/announcements')],
      actions: [
        if (_canManage) ...[
          AppButton.soft(_scheduled ? 'Send now' : 'Send again', onPressed: busy ? null : _resend),
          AppButton.danger('Delete', onPressed: busy ? null : _delete),
        ],
      ],
      child: content(
        () => AppSplit(
          flex: const [2, 1],
          minWidth: 280,
          children: [
            AppSection(
              title: 'Message',
              child: Text(textOr(a['message']), style: AppText.body.copyWith(height: 1.6)),
            ),
            AppSection(title: 'Delivery', child: _delivery()),
          ],
        ),
      ),
    );
  }

  Widget _delivery() {
    if (_scheduled) {
      return const Text(
        'Not sent yet. Scheduled announcements do not go out by themselves yet, '
        'so choose "Send now" when it is time.',
        style: AppText.body,
      );
    }
    final delivery = asMap(_announcement['delivery']);
    final delivered = asInt(delivery['delivered']) ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, key, color) in const [
          ('Delivered', 'delivered', AppColors.primary),
          ('Read', 'read', AppColors.success),
          ('Not read', 'not_read', AppColors.warning),
        ])
          BarRow(
            label: label,
            progress: delivered == 0 ? 0 : (asInt(delivery[key]) ?? 0) / delivered,
            value: '${asInt(delivery[key]) ?? 0}',
            color: color,
          ),
      ],
    );
  }
}
