import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';

class WebNotificationsPanel extends StatefulWidget {
  final VoidCallback? onViewAll;
  final VoidCallback onClose;

  const WebNotificationsPanel({
    super.key,
    this.onViewAll,
    required this.onClose,
  });

  @override
  State<WebNotificationsPanel> createState() => _WebNotificationsPanelState();
}

class _WebNotificationsPanelState extends State<WebNotificationsPanel> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _dividerColor = Color(0xFFF1F5F9);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ApiService.instance.getNotifications();
      if (!mounted) return;
      setState(() => _items = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (item['read_at'] != null) return;
    final id = (item['id'] as num?)?.toInt();
    if (id == null) return;
    try {
      await ApiService.instance.markNotificationRead(id);
      if (!mounted) return;
      setState(() => item['read_at'] = DateTime.now().toIso8601String());
    } catch (_) {}
  }

  Future<void> _markAllAsRead() async {
    final unread = _items.where((i) => i['read_at'] == null).toList();
    for (final item in unread) {
      await _markRead(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      constraints: const BoxConstraints(maxHeight: 460),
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
                Row(
                  children: [
                    if (_items.any((i) => i['read_at'] == null))
                      GestureDetector(
                        onTap: _markAllAsRead,
                        child: const Text(
                          'Mark all as read',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _primaryBlue,
                          ),
                        ),
                      ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: widget.onClose,
                      child: const Icon(Icons.close_rounded, size: 18, color: _textMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _dividerColor),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(28),
              child: CircularProgressIndicator(),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(18),
              child: Text(_error!, style: const TextStyle(fontSize: 12.5, color: Color(0xFFB91C1C))),
            )
          else if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Text('No notifications yet.', style: TextStyle(fontSize: 13, color: _textMuted)),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _items.length,
                separatorBuilder: (_, _) => const Divider(height: 1, color: _dividerColor),
                itemBuilder: (context, i) {
                  final item = _items[i];
                  final isUnread = item['read_at'] == null;
                  return InkWell(
                    onTap: () => _markRead(item),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (item['title'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: _textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item['body'] ?? ''} · ${formatRelativeTime(item['created_at']?.toString())}',
                                  style: const TextStyle(fontSize: 11.5, color: _textMuted),
                                ),
                              ],
                            ),
                          ),
                          if (isUnread)
                            const Padding(
                              padding: EdgeInsets.only(left: 8),
                              child: CircleAvatar(radius: 4, backgroundColor: _primaryBlue),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
