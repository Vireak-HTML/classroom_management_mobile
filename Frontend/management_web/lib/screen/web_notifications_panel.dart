import 'package:material_ui/material_ui.dart';

class WebNotificationItem {
  final String title;
  final String subtitle;
  bool isUnread;

  WebNotificationItem({
    required this.title,
    required this.subtitle,
    this.isUnread = false,
  });
}

class WebNotificationsPanel extends StatefulWidget {
  final List<WebNotificationItem>? initialItems;
  final VoidCallback? onViewAll;

  const WebNotificationsPanel({
    super.key,
    this.initialItems,
    this.onViewAll, required void Function() onClose, required List<WebNotificationItem> items,
  });

  static List<WebNotificationItem> directorDefaults() => [
        WebNotificationItem(
          title: 'New teacher requested',
          subtitle: 'Branch Manager A · 2 h ago',
          isUnread: true,
        ),
        WebNotificationItem(
          title: 'Siem Reap attendance is 88%',
          subtitle: 'Below the 92% minimum · 5 h ago',
          isUnread: true,
        ),
        WebNotificationItem(
          title: 'Report ready: Attendance summary',
          subtitle: 'Reports · Yesterday',
        ),
        WebNotificationItem(
          title: 'Exam schedule change sent',
          subtitle: 'Branch Manager D · 3 days ago',
        ),
      ];

  static List<WebNotificationItem> branchManagerDefaults() => [
        WebNotificationItem(
          title: 'Request needs info',
          subtitle: 'Lab equipment budget · 2 days ago',
          isUnread: true,
        ),
        WebNotificationItem(
          title: '2 classes need cover today',
          subtitle: 'Mrs. Reynolds, Dr. Aris · Today',
          isUnread: true,
        ),
        WebNotificationItem(
          title: 'Attendance not submitted',
          subtitle: 'World History II · Today',
        ),
        WebNotificationItem(
          title: 'Request approved',
          subtitle: 'Exam week schedule change · 3 days ago',
        ),
      ];

  @override
  State<WebNotificationsPanel> createState() => _WebNotificationsPanelState();
}

class _WebNotificationsPanelState extends State<WebNotificationsPanel> {
  late List<WebNotificationItem> _items;

  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _dividerColor = Color(0xFFF1F5F9);

  @override
  void initState() {
    super.initState();
    _items = widget.initialItems ?? WebNotificationsPanel.directorDefaults();
  }

  void _markAllAsRead() {
    setState(() {
      for (final item in _items) {
        item.isUnread = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 340,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Notifications',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _textDark,
                  ),
                ),
                GestureDetector(
                  onTap: _markAllAsRead,
                  child: const Text(
                    'Mark all as read',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _dividerColor),
          ...List.generate(_items.length, (i) {
            final item = _items[i];
            return Column(
              children: [
                InkWell(
                  onTap: () => setState(() => item.isUnread = false),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: _textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (item.isUnread)
                          const CircleAvatar(
                            radius: 4,
                            backgroundColor: _primaryBlue,
                          ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: _dividerColor),
              ],
            );
          }),
          InkWell(
            onTap: widget.onViewAll,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(16),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'View all',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _primaryBlue,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}