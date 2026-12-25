import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import 'chat_screen.dart';
import 'new_message_screen.dart';
import 'notifications_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> with Loads {
  List<Json> _conversations = [];
  bool _unreadOnly = false;
  String _search = '';

  @override
  AppTab get tab => AppTab.inbox;

  @override
  Future<VoidCallback> fetch() async {
    final [conversations, notifications] = await Future.wait([
      Api.instance.get('/conversations'),
      Api.instance.get('/notifications'),
    ]);
    return () {
      _conversations = asMaps(conversations);
      unread.update(conversations: conversations, notifications: notifications);
    };
  }

  @override
  Widget build(BuildContext context) {
    final withNew = _conversations.where((c) => unreadIn(c) > 0).length;
    final shown = _conversations.where((c) {
      final last = asMaps(c['messages']).firstOrNull;
      return (!_unreadOnly || unreadIn(c) > 0) && matches(_search, [conversationTitle(c), last?['body']]);
    }).toList();
    return AppPage(
      title: 'Inbox',
      tab: tab,
      onRefresh: reload,
      actions: [
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => open<void>(const NotificationsScreen()),
          icon: ListenableBuilder(
            listenable: unread,
            builder: (_, _) => Badge.count(
              count: unread.news,
              isLabelVisible: unread.news > 0,
              child: const Icon(Icons.notifications_none),
            ),
          ),
        ),
      ],
      fab: AppFab('New message', icon: Icons.edit_outlined, onPressed: () => open<void>(const NewMessageScreen())),
      children: content(() => [
            if (_conversations.isEmpty)
              EmptyNote(
                Api.instance.isTeacher
                    ? 'Write to a student or to a whole class.'
                    : 'Write to your teachers and classmates.',
                title: 'No messages yet',
                icon: Icons.chat_bubble_outline,
              )
            else ...[
              SearchField(hint: 'Search messages', onChanged: (v) => setState(() => _search = v)),
              FilterPills(
                options: {false: 'All', true: 'Unread $withNew'},
                value: _unreadOnly,
                onChanged: (v) => setState(() => _unreadOnly = v),
              ),
              if (shown.isEmpty)
                Note(_unreadOnly && _search.isEmpty ? 'You have read everything.' : 'Nothing matches.', center: true)
              else
                ListCard(children: [for (final c in shown) _row(c)]),
            ],
          ]),
    );
  }

  Widget _row(Json c) {
    final last = asMaps(c['messages']).firstOrNull;
    final mine = asInt(last?['sender_id']) == Api.instance.userId;
    final person = otherPerson(c);
    final count = unreadIn(c);
    return RowTile(
      leading: Avatar(name: conversationTitle(c), url: c['school_class_id'] == null ? person['avatar_url'] : null),
      title: conversationTitle(c),
      subtitle: last == null ? '' : '${mine ? 'You: ' : ''}${textOr(last['body']).replaceAll('\n', ' ')}',
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Note(agoText(last?['created_at'] ?? c['updated_at'])),
          if (count > 0) Badge.count(count: count, backgroundColor: context.colors.primary),
        ],
      ),
      onTap: () => open<void>(ChatScreen(conversation: c)),
    );
  }
}

/// The other person in a conversation between two people.
Json otherPerson(Json conversation) =>
    asMaps(conversation['participants']).where((p) => asInt(p['id']) != Api.instance.userId).firstOrNull ?? {};

String conversationTitle(Json conversation) => conversation['school_class_id'] == null
    ? textOr(otherPerson(conversation)['name'], textOr(conversation['subject'], 'Conversation'))
    : '${textOr(conversation['subject'], 'Class')} · Class group';
