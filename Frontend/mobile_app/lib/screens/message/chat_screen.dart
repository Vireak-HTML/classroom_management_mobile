import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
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
    _lifecycle = AppLifecycleListener(onHide: () => _timer?.cancel(), onShow: _startChecking);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Messages aren't pushed to the phone, so an open chat looks for new ones.
  void _startChecking() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (loaded && _conversation != null && !busy) reload(quiet: true);
    });
  }

  @override
  Future<VoidCallback> fetch() async {
    final conversation = _conversation ?? await _find();
    if (conversation == null) return () {};
    final path = '/conversations/${conversation['id']}';
    final messages = asMaps(await Api.instance.get('$path/messages'));
    if (messages.length > _messages.length) await Api.instance.post('$path/read');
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
    return Scaffold(
      bottomNavigationBar: BottomArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AppField(
                controller: _text,
                hint: 'Message',
                capitals: TextCapitalization.sentences,
                action: TextInputAction.send,
                onSubmitted: _send,
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filled(
              tooltip: 'Send',
              onPressed: busy ? null : _send, // also while messages load: the API finds the conversation
              style: IconButton.styleFrom(fixedSize: const Size(48, 48), backgroundColor: c.primary, foregroundColor: Colors.white),
              icon: busy
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.arrow_upward),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    children: [
                      const AppBackButton(),
                      const SizedBox(width: 12),
                      Avatar(name: _title, url: isClass ? null : person['avatar_url']),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.onSurface),
                            ),
                            if (!isClass && role.isNotEmpty) Note(role[0].toUpperCase() + role.substring(1)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _list(isClass)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(bool isClass) {
    if (!loaded || _messages.isEmpty) {
      return ListView(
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width.clamp(0, 480) * 0.76),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: mine ? c.primary : c.card,
          borderRadius: BorderRadius.circular(16).copyWith(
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
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.primaryText),
              ),
              const SizedBox(height: 3),
            ],
            SelectableText(
              textOr(message['body']),
              style: TextStyle(fontSize: 15, height: 1.35, color: mine ? Colors.white : c.onSurface),
            ),
            const SizedBox(height: 4),
            Text(
              clockText(at.hour, at.minute),
              style: TextStyle(fontSize: 11, color: mine ? Colors.white70 : c.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
