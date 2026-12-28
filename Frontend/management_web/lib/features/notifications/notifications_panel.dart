import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/rows.dart';
import 'browser_note.dart';
import 'news.dart';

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
  final _news = News.instance;

  @override
  Future<VoidCallback> fetch() async {
    await _news.load();
    return () {};
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 520),
        // News that arrives while the panel is open shows up in it.
        child: ListenableBuilder(listenable: _news, builder: (_, _) => _panel()),
      );

  Widget _panel() => Column(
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
                  if (_news.unread > 0)
                    TextButton(onPressed: busy ? null : () => submit(_news.markAllRead), child: const Text('Mark all as read')),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(),
            const BrowserNote(padding: EdgeInsets.fromLTRB(20, 14, 20, 2)),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: content(
                  () => AppList(
                    empty: 'No notifications yet.',
                    children: [
                      for (final item in _news.items)
                        AppListRow(
                          title: textOr(item['title']),
                          subtitle: '${textOr(item['body'], '')} · ${formatRelativeTime(item['created_at'] as String?)}',
                          trailing: News.isUnread(item)
                              ? Semantics(
                                  label: 'Not read yet',
                                  child: const CircleAvatar(radius: 4, backgroundColor: AppColors.primary),
                                )
                              : null,
                          onTap: News.isUnread(item) ? () => submit(() => _news.markRead(item)) : null,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
      );
}
