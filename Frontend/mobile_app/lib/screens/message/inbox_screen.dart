import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/main_shell.dart';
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
  int _news = 0;
  bool _unreadOnly = false;
  String _search = '';

  @override
  int get tab => inboxTab;

  @override
  Future<VoidCallback> fetch() async {
    final [conversations, notifications] = await Future.wait([
      Api.instance.get('/conversations'),
      Api.instance.get('/notifications'),
    ]);
    return () {
      _conversations = asMaps(conversations);
      _news = asMaps(notifications).where((n) => n['read_at'] == null).length;
    };
  }

  static int _unread(Json c) => asInt(c['unread_count']) ?? 0;

  @override
  Widget build(BuildContext context) {
    final unread = _conversations.where((c) => _unread(c) > 0).length;
    final shown = _conversations.where((c) {
      final last = asMaps(c['messages']).firstOrNull;
      return (!_unreadOnly || _unread(c) > 0) && '${conversationTitle(c)} ${last?['body']}'.toLowerCase().contains(_search);
    }).toList();
    return AppPage(
      title: 'Inbox',
      logo: Icons.chat_bubble_outline,
      onRefresh: reload,
      trailing: Badge(
        isLabelVisible: _news > 0,
        label: Text('$_news'),
        child: CircleButton(
          icon: Icons.notifications_none,
          tooltip: 'Notifications',
          onPressed: () => open<void>(const NotificationsScreen()),
        ),
      ),
      fab: AppFab(tooltip: 'New message', icon: Icons.edit_outlined, onPressed: () => open<void>(const NewMessageScreen())),
      children: content(() => [
            if (_conversations.isEmpty)
              EmptyNote(
                Api.instance.isTeacher
                    ? 'Write to a student or to a whole class with the pencil button.'
                    : 'Write to your teachers and classmates with the pencil button.',
                title: 'No messages yet',
                icon: Icons.chat_bubble_outline,
              )
            else ...[
              SearchField(hint: 'Search messages', onChanged: (v) => setState(() => _search = v.toLowerCase())),
              FilterPills(
                options: {false: 'All', true: 'Unread $unread'},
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
    final unread = _unread(c);
    return RowTile(
      leading: Avatar(name: conversationTitle(c), url: c['school_class_id'] == null ? person['avatar_url'] : null, size: 44),
      title: conversationTitle(c),
      subtitle: last == null ? '' : '${mine ? 'You: ' : ''}${textOr(last['body']).replaceAll('\n', ' ')}',
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Note(agoText(last?['created_at'] ?? c['updated_at'])),
          if (unread > 0) ...[const SizedBox(height: 6), Badge(label: Text('$unread'), backgroundColor: context.colors.primary)],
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
