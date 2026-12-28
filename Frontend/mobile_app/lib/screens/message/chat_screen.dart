import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../services/push.dart';
import '../../widgets/ui.dart';
import 'inbox_screen.dart';

/// Messages with one person or a class. Opened from the inbox with a [conversation], or from
/// elsewhere with a [person] or, for its teacher, a [schoolClass].
class ChatScreen extends StatefulWidget {
  const ChatScreen({this.conversation, this.person, this.schoolClass, super.key});

  final Json? conversation;
  final Json? person;
  final Json? schoolClass;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with Loads, Busy {
  final _text = TextEditingController();
  late Json? _conversation = widget.conversation;
  List<Json> _messages = [];
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _startChecking();
    _lifecycle = AppLifecycleListener(onHide: () => _timer?.cancel(), onShow: _onShow);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Only for when messages can't come by themselves: then an open chat looks for new ones.
  void _startChecking() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!phoneNews.active) _check();
    });
  }

  void _check() {
    if (loaded && _conversation != null && !busy) reload(quiet: true);
  }

  /// In the background the phone shows new messages, but doesn't tell the app.
  void _onShow() {
    _check();
    _startChecking();
  }

  @override
  bool onNews(Json about) {
    final id = asInt(about['conversation_id']);
    if (id == null || id != asInt(_conversation?['id'])) return false;
    _check();
    return ModalRoute.of(context)?.isCurrent ?? false;
  }

  @override
  Future<VoidCallback> fetch() async {
    final conversation = _conversation ?? await _find();
    if (conversation == null) return () {};
    final path = '/conversations/${conversation['id']}';
    // Only what is new. The last few are asked for again, because of two messages sent at the same
    // moment the older one can arrive last.
    final after = _messages.isEmpty ? null : asInt(_messages[max(0, _messages.length - 5)]['id'])! - 1;
    final known = {for (final m in _messages) m['id']};
    final found = asMaps(await Api.instance.get('$path/messages', {'after': after}));
    final fresh = found.where((m) => !known.contains(m['id'])).toList();
    if (fresh.isNotEmpty) await Api.instance.post('$path/read');
    final messages = [..._messages, ...fresh]..sort((a, b) => asInt(a['id'])!.compareTo(asInt(b['id'])!));
    return () {
      _conversation = conversation;
      _messages = messages;
    };
  }

  /// The earlier conversation with this person or class, if there is one.
  Future<Json?> _find() async {
    final all = asMaps(await Api.instance.get('/conversations'));
    return all.where((c) {
      if (widget.schoolClass != null) return c['school_class_id'] == widget.schoolClass!['id'];
      return c['school_class_id'] == null && asMaps(c['participants']).length == 2 && otherPerson(c)['id'] == widget.person?['id'];
    }).firstOrNull;
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    final classId = widget.schoolClass?['id'] ?? _conversation?['school_class_id'];
    final sent = await run(() async {
      if (classId != null && Api.instance.isTeacher) {
        // This way the group also includes students who joined since the last message.
        _conversation = asMap(await Api.instance.post('/conversations', {'school_class_id': classId, 'body': text}));
      } else if (_conversation == null) {
        _conversation = asMap(await Api.instance.post('/conversations', {'recipient_id': widget.person!['id'], 'body': text}));
      } else {
        await Api.instance.post('/conversations/${_conversation!['id']}/messages', {'body': text});
      }
    });
    if (!sent || !mounted) return;
    _text.clear();
    await reload(quiet: true);
  }

  String get _title {
    if (_conversation != null) return conversationTitle(_conversation!);
    return widget.schoolClass == null ? textOr(widget.person?['name']) : '${widget.schoolClass!['name']} · Class group';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isClass = widget.schoolClass != null || _conversation?['school_class_id'] != null;
    final person = widget.person ?? (_conversation == null ? const <String, dynamic>{} : otherPerson(_conversation!));
    final role = textOr(person['role']).replaceAll('_', ' ');
    return PageFrame(
      barHeight: 68,
      centerTitle: false,
      title: Row(
        spacing: Space.m,
        children: [
          Avatar(name: _title, url: isClass ? null : person['avatar_url']),
          Expanded(
            child: PageTitle(
              _title,
              subtitle: isClass || role.isEmpty ? '' : role[0].toUpperCase() + role.substring(1),
            ),
          ),
        ],
      ),
      bottom: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: Space.s,
        children: [
          Expanded(
            child: AppField(
              controller: _text,
              hint: 'Message',
              maxLines: 5, // a long message stays readable while it is written
              capitals: TextCapitalization.sentences,
              action: TextInputAction.send,
              onSubmitted: _send,
            ),
          ),
          IconButton.filled(
            tooltip: 'Send',
            onPressed: busy ? null : _send, // also while messages load: the API finds the conversation
            style: IconButton.styleFrom(
              fixedSize: const Size.square(48),
              backgroundColor: c.primary,
              foregroundColor: Colors.white,
            ),
            icon: busy
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.arrow_upward),
          ),
        ],
      ),
      body: _list(isClass),
    );
  }

  Widget _list(bool isClass) {
    if (!loaded || _messages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(Space.l),
        children: content(() => [
              EmptyNote(
                isClass ? 'Everyone in the class gets your message.' : 'Say hello.',
                title: 'No messages yet',
                icon: Icons.chat_bubble_outline,
              ),
            ]),
      );
    }
    // Starts at the newest message and stays there while new ones arrive.
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
      itemCount: _messages.length,
      itemBuilder: (context, i) {
        final index = _messages.length - 1 - i;
        final message = _messages[index];
        final at = parseTime(message['created_at']) ?? DateTime.now();
        final before = index == 0 ? null : parseTime(_messages[index - 1]['created_at']);
        return Column(
          children: [
            if (before == null || !isSameDay(before, at))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Note(isSameDay(at, DateTime.now()) ? 'Today' : dayText(at)),
              ),
            _Bubble(message: message, at: at, showSender: isClass),
          ],
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.at, required this.showSender});

  final Json message;
  final DateTime at;
  final bool showSender;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final mine = asInt(message['sender_id']) == Api.instance.userId;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width.clamp(0, maxPageWidth) * 0.76),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? c.primary : c.card,
          borderRadius: BorderRadius.circular(Corner.m).copyWith(
            bottomRight: mine ? const Radius.circular(4) : null,
            bottomLeft: mine ? null : const Radius.circular(4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showSender && !mine) ...[
              Text(
                textOr(asMap(message['sender'])['name']),
                style: context.text.labelMedium!.copyWith(color: c.primaryText),
              ),
            ],
            SelectableText(
              textOr(message['body']),
              style: context.text.bodyLarge!.copyWith(color: mine ? Colors.white : null),
            ),
            Text(
              clockText(at.hour, at.minute),
              style: context.text.bodySmall!.copyWith(color: mine ? Colors.white : c.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
