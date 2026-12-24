import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/rows.dart';
import 'notifications_api.dart';

/// Opens the panel below the bell. Esc or a click next to it closes it.
Future<void> showNotifications(BuildContext context) => showDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      barrierLabel: 'Close the notifications',
      animationStyle: AnimationStyle(duration: AppMotion.of(context), curve: AppMotion.curve),
      builder: (_) => const Dialog(
        alignment: Alignment.topRight,
        insetPadding: EdgeInsets.fromLTRB(12, AppLayout.topBar + 4, 12, 24),
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: AppColors.border),
        ),
        child: NotificationsPanel(),
      ),
    );

class NotificationsPanel extends StatefulWidget {
  const NotificationsPanel({super.key});

  @override
  State<NotificationsPanel> createState() => _NotificationsPanelState();
}

class _NotificationsPanelState extends State<NotificationsPanel> with ApiScreen {
  List<Map<String, dynamic>> _items = [];

  @override
  Future<VoidCallback> fetch() async {
    final items = await ApiService.instance.getNotifications();
    return () => _items = items;
  }

  static bool _isUnread(Map<String, dynamic> item) => item['read_at'] == null;

  Future<void> _markRead(Iterable<Map<String, dynamic>> items) => submit(() async {
        for (final item in items.where(_isUnread).toList()) {
          await ApiService.instance.markNotificationRead(asInt(item['id'])!);
          if (mounted) setState(() => item['read_at'] = DateTime.now().toIso8601String());
        }
      });

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      namesRoute: true,
                      header: true,
                      headingLevel: 1,
                      child: const Text('Notifications', style: AppText.heading),
                    ),
                  ),
                  if (_items.any(_isUnread))
                    TextButton(onPressed: busy ? null : () => _markRead(_items), child: const Text('Mark all as read')),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: content(
                  () => AppList(
                    empty: 'No notifications yet.',
                    children: [
                      for (final item in _items)
                        AppListRow(
                          title: textOr(item['title']),
                          subtitle: '${textOr(item['body'], '')} · ${formatRelativeTime(item['created_at'] as String?)}',
                          trailing: _isUnread(item)
                              ? Semantics(
                                  label: 'Not read yet',
                                  child: const CircleAvatar(radius: 4, backgroundColor: AppColors.primary),
                                )
                              : null,
                          onTap: _isUnread(item) ? () => _markRead([item]) : null,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
