import 'package:material_ui/material_ui.dart';

class ConversationItem {
  final String initials;
  final String title;
  final String preview;
  final String time;
  final int unreadCount;

  const ConversationItem({
    required this.initials,
    required this.title,
    required this.preview,
    required this.time,
    this.unreadCount = 0,
  });
}

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedNavIndex = 2;
  String _searchQuery = '';

  static const Color _bgColor = Color(0xFFF6F8FC);
  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _avatarBg = Color(0xFFD6E4FF);
  static const Color _navPillBg = Color(0xFFDCE8FD);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _borderGray = Color(0xFFCBD5E1);
  static const Color _dividerColor = Color(0xFFF1F5F9);

  final List<ConversationItem> _conversations = const [
    ConversationItem(
      initials: 'B1',
      title: 'Bio 101-A · Class group',
      preview: 'Reminder: essay due today',
      time: '10 min',
      unreadCount: 2,
    ),
    ConversationItem(
      initials: 'LV',
      title: 'Ly Vothana',
      preview: 'Can I resubmit my lab?',
      time: '1 h',
      unreadCount: 1,
    ),
    ConversationItem(
      initials: 'CK',
      title: 'Parent of Chloe Kim',
      preview: 'Thank you for the update',
      time: 'Yesterday',
    ),
    ConversationItem(
      initials: 'AA',
      title: 'Avery Anderson',
      preview: 'Question about the quiz',
      time: 'Mon',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ConversationItem> get _filteredConversations {
    if (_searchQuery.isEmpty) return _conversations;
    final q = _searchQuery.toLowerCase();
    return _conversations.where((item) {
      return item.title.toLowerCase().contains(q) ||
          item.preview.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredConversations;

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(),
                _buildSearchBar(),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 150),
                    child: Container(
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
                      child: items.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(
                                child: Text(
                                  'No messages found',
                                  style: TextStyle(color: _textMuted),
                                ),
                              ),
                            )
                          : Column(
                              children: List.generate(items.length, (index) {
                                return Column(
                                  children: [
                                    _buildConversationRow(items[index]),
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
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              right: 20,
              bottom: 92,
              child: GestureDetector(
                onTap: () {
                  // Navigate to NewMessageScreen
                },
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _primaryBlue,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _primaryBlue.withValues(alpha: 0.32),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: _buildBottomNav(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Center(
            child: Text(
              'Inbox',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _textDark,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: _avatarBg,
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
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: _borderGray),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          style: const TextStyle(fontSize: 15, color: _textDark),
          decoration: const InputDecoration(
            hintText: 'Search messages',
            hintStyle: TextStyle(color: _textMuted, fontSize: 15),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildConversationRow(ConversationItem item) {
    return InkWell(
      onTap: () {
        // Navigate to ChatScreen
      },
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: _avatarBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                item.initials,
                style: const TextStyle(
                  color: _primaryBlue,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: _textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.time,
                  style: const TextStyle(
                    fontSize: 12,
                    color: _textMuted,
                  ),
                ),
                if (item.unreadCount > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: _primaryBlue,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${item.unreadCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    const items = [
      (icon: Icons.school_outlined, label: 'Classes'),
      (icon: Icons.calendar_today_outlined, label: 'Calendar'),
      (icon: Icons.chat_bubble_outline_rounded, label: 'Inbox'),
      (icon: Icons.person_outline_rounded, label: 'Account'),
    ];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: _navPillBg,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        children: List.generate(items.length, (index) {
          final isSelected = _selectedNavIndex == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedNavIndex = index),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? _primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      items[index].icon,
                      size: 20,
                      color: isSelected ? Colors.white : _textDark,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[index].label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : _textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}