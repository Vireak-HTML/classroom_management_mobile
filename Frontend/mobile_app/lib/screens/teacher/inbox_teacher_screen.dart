import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../role_selection_screen.dart';
import 'calendar_teacher_screen.dart';
import 'my_classes_teacher_screen.dart';

/// Teacher Inbox screen for ClassMaster.
///
/// This screen is kept in its own file and reuses only the shared theme tokens.
/// Conversation entries below are sample UI data; connect them to the messaging
/// backend when that feature is implemented.
class InboxTeacherScreen extends StatefulWidget {
  const InboxTeacherScreen({super.key});

  @override
  State<InboxTeacherScreen> createState() => _InboxTeacherScreenState();
}

class _InboxTeacherScreenState extends State<InboxTeacherScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'All';
  String _query = '';

  static const List<_InboxConversation> _conversations = [
    _InboxConversation(
      name: 'Olivia Davis',
      relationship: 'Parent · Advanced Mathematics',
      initials: 'OD',
      message: 'Could you clarify the homework due this Friday?',
      time: '10:42 AM',
      unreadCount: 2,
      isUnread: true,
      color: Color(0xFFE1EAFE),
    ),
    _InboxConversation(
      name: 'Ethan Wilson',
      relationship: 'Student · Physics 101',
      initials: 'EW',
      message: 'I have uploaded the lab report. Please review it.',
      time: '09:18 AM',
      unreadCount: 1,
      isUnread: true,
      color: Color(0xFFFFE8D5),
    ),
    _InboxConversation(
      name: 'School Office',
      relationship: 'Administration',
      initials: 'SO',
      message: 'Reminder: staff meeting at 3:30 PM today.',
      time: 'Yesterday',
      unreadCount: 0,
      isUnread: false,
      color: Color(0xFFE4F5E9),
    ),
    _InboxConversation(
      name: 'Sophia Martinez',
      relationship: 'Parent · Computer Science',
      initials: 'SM',
      message: 'Thank you for the feedback on her project.',
      time: 'Yesterday',
      unreadCount: 0,
      isUnread: false,
      color: Color(0xFFF0E7FF),
    ),
    _InboxConversation(
      name: 'Noah Johnson',
      relationship: 'Student · Advanced Mathematics',
      initials: 'NJ',
      message: 'When will the semester results be available?',
      time: 'Mon',
      unreadCount: 0,
      isUnread: false,
      color: Color(0xFFFFE6EB),
    ),
    _InboxConversation(
      name: 'Ava Thompson',
      relationship: 'Parent · Physics 101',
      initials: 'AT',
      message: 'I would like to discuss Ava’s recent progress.',
      time: 'Mon',
      unreadCount: 0,
      isUnread: false,
      color: Color(0xFFE3F2F8),
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_InboxConversation> get _visibleConversations {
    final normalizedQuery = _query.trim().toLowerCase();

    return _conversations.where((conversation) {
      final matchesFilter = _activeFilter == 'All' || conversation.isUnread;
      final searchableText =
          '${conversation.name} ${conversation.relationship} ${conversation.message}'
              .toLowerCase();
      final matchesQuery =
          normalizedQuery.isEmpty || searchableText.contains(normalizedQuery);

      return matchesFilter && matchesQuery;
    }).toList();
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double pageWidth =
              constraints.maxWidth < 440.0 ? constraints.maxWidth : 440.0;

          return Center(
            child: SizedBox(
              width: pageWidth,
              height: constraints.maxHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 48, 20, 160),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _InboxHeader(),
                                const SizedBox(height: 24),
                                _SearchField(
                                  controller: _searchController,
                                  onChanged: (value) {
                                    setState(() => _query = value);
                                  },
                                  onClear: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                ),
                                const SizedBox(height: 16),
                                _InboxFilters(
                                  activeFilter: _activeFilter,
                                  unreadCount: _conversations
                                      .where((item) => item.isUnread)
                                      .length,
                                  onSelected: (filter) {
                                    setState(() => _activeFilter = filter);
                                  },
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Messages',
                                        style: TextStyle(
                                          color: AppColors.onSurface,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${_visibleConversations.length} conversations',
                                      style: const TextStyle(
                                        color: AppColors.onSurfaceVariant,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (_visibleConversations.isEmpty)
                                  const _EmptyInbox()
                                else
                                  ..._visibleConversations.map(
                                    (conversation) => Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: _ConversationTile(
                                        conversation: conversation,
                                        onTap: () => _showNotice(
                                          'Conversation with ${conversation.name} will open here.',
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 24,
                    child: _TeacherInboxNavigation(
                      onTap: (label) {
                        if (label == 'Classes') {
                          Navigator.of(context).pushReplacement(
                            PageRouteBuilder<void>(
                              pageBuilder: (context, animation, _) =>
                                  const MyClassesTeacherScreen(),
                              transitionDuration: Duration.zero,
                              reverseTransitionDuration: Duration.zero,
                            ),
                          );
                        } else if (label == 'Calendar') {
                          Navigator.of(context).pushReplacement(
                            PageRouteBuilder<void>(
                              pageBuilder: (context, animation, _) =>
                                  const CalendarTeacherScreen(),
                              transitionDuration: Duration.zero,
                              reverseTransitionDuration: Duration.zero,
                            ),
                          );
                        } else if (label == 'Account') {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) => const RoleSelectionScreen(),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  Positioned(
                    right: 20,
                    bottom: 104,
                    child: _ComposeButton(
                      onPressed: () => _showNotice(
                        'The new message flow will be implemented separately.',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InboxConversation {
  const _InboxConversation({
    required this.name,
    required this.relationship,
    required this.initials,
    required this.message,
    required this.time,
    required this.unreadCount,
    required this.isUnread,
    required this.color,
  });

  final String name;
  final String relationship;
  final String initials;
  final String message;
  final String time;
  final int unreadCount;
  final bool isUnread;
  final Color color;
}

class _InboxHeader extends StatelessWidget {
  const _InboxHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.chat_bubble_outline_rounded,
            color: Colors.white,
            size: 21,
          ),
        ),
        const Expanded(
          child: Text(
            'Inbox',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.w600,
              height: 1,
              letterSpacing: -0.45,
            ),
          ),
        ),
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.primaryContainer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Text(
            'MF',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search messages',
        hintStyle: const TextStyle(
          color: Color(0xFF858B9A),
          fontSize: 14,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.onSurfaceVariant,
          size: 21,
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
        filled: true,
        fillColor: AppColors.card,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.3),
        ),
      ),
    );
  }
}

class _InboxFilters extends StatelessWidget {
  const _InboxFilters({
    required this.activeFilter,
    required this.unreadCount,
    required this.onSelected,
  });

  final String activeFilter;
  final int unreadCount;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _FilterChip(
          label: 'All',
          selected: activeFilter == 'All',
          onTap: () => onSelected('All'),
        ),
        const SizedBox(width: 8),
        _FilterChip(
          label: 'Unread',
          count: unreadCount,
          selected: activeFilter == 'Unread',
          onTap: () => onSelected('Unread'),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.card,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (count != null && count! > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.18)
                        : AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.primaryDark,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.onTap,
  });

  final _InboxConversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: conversation.isUnread
                  ? AppColors.primaryContainer
                  : AppColors.divider,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 16,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ConversationAvatar(
                initials: conversation.initials,
                color: conversation.color,
                isUnread: conversation.isUnread,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            conversation.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.onSurface,
                              fontSize: 15,
                              fontWeight: conversation.isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          conversation.time,
                          style: TextStyle(
                            color: conversation.isUnread
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                            fontSize: 11,
                            fontWeight: conversation.isUnread
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      conversation.relationship,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 11,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            conversation.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: conversation.isUnread
                                  ? AppColors.onSurface
                                  : AppColors.onSurfaceVariant,
                              fontSize: 12,
                              height: 1.3,
                              fontWeight: conversation.isUnread
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        if (conversation.unreadCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            constraints: const BoxConstraints(minWidth: 20),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${conversation.unreadCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _ConversationAvatar extends StatelessWidget {
  const _ConversationAvatar({
    required this.initials,
    required this.color,
    required this.isUnread,
  });

  final String initials;
  final Color color;
  final bool isUnread;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: isUnread
            ? Border.all(color: AppColors.primaryContainer, width: 1.5)
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          color: AppColors.primaryDark,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.mark_email_read_outlined,
            size: 36,
            color: AppColors.onSurfaceVariant,
          ),
          SizedBox(height: 12),
          Text(
            'No messages found',
            style: TextStyle(
              color: AppColors.onSurface,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Try another search or switch to All messages.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComposeButton extends StatelessWidget {
  const _ComposeButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: FloatingActionButton(
        heroTag: 'teacher-inbox-compose',
        onPressed: onPressed,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 8,
        shape: const CircleBorder(),
        child: const Icon(Icons.edit_outlined, size: 23),
      ),
    );
  }
}

class _TeacherInboxNavigation extends StatelessWidget {
  const _TeacherInboxNavigation({required this.onTap});

  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    const items = <_NavigationItemData>[
      _NavigationItemData('Classes', Icons.school_outlined),
      _NavigationItemData('Calendar', Icons.calendar_month_outlined),
      _NavigationItemData('Inbox', Icons.chat_bubble_outline_rounded),
      _NavigationItemData('Account', Icons.person_outline_rounded),
    ];

    return Container(
      height: 64,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: items.map((item) {
          final isActive = item.label == 'Inbox';
          return Expanded(
            child: Material(
              color: isActive ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: () => onTap(item.label),
                borderRadius: BorderRadius.circular(999),
                child: SizedBox.expand(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.icon,
                        size: 20,
                        color: isActive
                            ? Colors.white
                            : AppColors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        style: TextStyle(
                          color: isActive
                              ? Colors.white
                              : AppColors.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _NavigationItemData {
  const _NavigationItemData(this.label, this.icon);

  final String label;
  final IconData icon;
}
