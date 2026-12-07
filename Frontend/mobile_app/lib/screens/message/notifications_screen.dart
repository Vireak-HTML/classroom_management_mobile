import 'package:material_ui/material_ui.dart';

enum NotificationCategory { assignments, attendance, news }

class NotificationItem {
  final String badgeLetter;
  final Color badgeBg;
  final Color badgeTextColor;
  final String title;
  final String subtitle;
  final String timeAgo;
  final NotificationCategory category;
  final bool isToday;
  bool isUnread;

  NotificationItem({
    required this.badgeLetter,
    required this.badgeBg,
    required this.badgeTextColor,
    required this.title,
    required this.subtitle,
    required this.timeAgo,
    required this.category,
    required this.isToday,
    this.isUnread = false,
  });
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _selectedFilter = 'All';

  static const Color _bgColor = Color(0xFFF6F8FC);
  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _blueBadgeBg = Color(0xFFD6E4FF);
  static const Color _greenBadgeBg = Color(0xFF4ADE80);
  static const Color _greenBadgeText = Color(0xFF14532D);
  static const Color _orangeBadgeBg = Color(0xFFFDE6C4);
  static const Color _orangeBadgeText = Color(0xFF78350F);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _borderGray = Color(0xFFCBD5E1);
  static const Color _dividerColor = Color(0xFFF1F5F9);

  final List<String> _filters = const [
    'All',
    'Assignments',
    'Attendance',
    'News',
  ];

  final List<NotificationItem> _notifications = [
    NotificationItem(
      badgeLetter: 'A',
      badgeBg: _blueBadgeBg,
      badgeTextColor: _primaryBlue,
      title: 'Photosynthesis Essay',
      subtitle: '18 of 24 turned in · Bio 101-A',
      timeAgo: '10 min ago',
      category: NotificationCategory.assignments,
      isToday: true,
      isUnread: true,
    ),
    NotificationItem(
      badgeLetter: 'C',
      badgeBg: _greenBadgeBg,
      badgeTextColor: _greenBadgeText,
      title: 'Advanced Mathematics',
      subtitle: 'Starts in 15 min · Room 302',
      timeAgo: '25 min ago',
      category: NotificationCategory.attendance,
      isToday: true,
      isUnread: true,
    ),
    NotificationItem(
      badgeLetter: 'N',
      badgeBg: _orangeBadgeBg,
      badgeTextColor: _orangeBadgeText,
      title: 'Spring Spirit Week',
      subtitle: 'New announcement from the office',
      timeAgo: '2 h ago',
      category: NotificationCategory.news,
      isToday: true,
      isUnread: true,
    ),
    NotificationItem(
      badgeLetter: 'A',
      badgeBg: _blueBadgeBg,
      badgeTextColor: _primaryBlue,
      title: 'Cellular Mitosis Lab',
      subtitle: 'Due Friday · Bio 101-B',
      timeAgo: 'Yesterday',
      category: NotificationCategory.assignments,
      isToday: false,
    ),
    NotificationItem(
      badgeLetter: 'P',
      badgeBg: _greenBadgeBg,
      badgeTextColor: _greenBadgeText,
      title: 'Attendance submitted',
      subtitle: 'Physics 101 · 21 students',
      timeAgo: 'Mon',
      category: NotificationCategory.attendance,
      isToday: false,
    ),
  ];

  List<NotificationItem> _filteredItems({required bool today}) {
    return _notifications.where((item) {
      if (item.isToday != today) return false;
      switch (_selectedFilter) {
        case 'Assignments':
          return item.category == NotificationCategory.assignments;
        case 'Attendance':
          return item.category == NotificationCategory.attendance;
        case 'News':
          return item.category == NotificationCategory.news;
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final todayItems = _filteredItems(today: true);
    final earlierItems = _filteredItems(today: false);

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildFilterChips(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                children: [
                  if (todayItems.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'TODAY',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: _textMuted,
                        ),
                      ),
                    ),
                    _buildNotificationCard(todayItems),
                    const SizedBox(height: 18),
                  ],
                  if (earlierItems.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'EARLIER',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: _textMuted,
                        ),
                      ),
                    ),
                    _buildNotificationCard(earlierItems),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.chevron_left_rounded,
                color: _textDark,
                size: 24,
              ),
            ),
          ),
          const Text(
            'Notifications',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: _blueBadgeBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text(
              'MF',
              style: TextStyle(
                color: _primaryBlue,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: _filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilter = filter),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? _primaryBlue : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: isSelected ? null : Border.all(color: _borderGray),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : _textDark,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildNotificationCard(List<NotificationItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          return Column(
            children: [
              InkWell(
                onTap: () => setState(() => item.isUnread = false),
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: item.badgeBg,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            item.badgeLetter,
                            style: TextStyle(
                              color: item.badgeTextColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.subtitle,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: _textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.timeAgo,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: _textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.isUnread)
                        const Padding(
                          padding: EdgeInsets.only(top: 6, left: 8),
                          child: CircleAvatar(
                            radius: 4.5,
                            backgroundColor: _primaryBlue,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (index < items.length - 1)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: _dividerColor,
                ),
            ],
          );
        }),
      ),
    );
  }
}