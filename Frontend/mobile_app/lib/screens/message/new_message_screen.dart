import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import 'chat_screen.dart';

/// Picks who to write to. The chat opens in its place.
class NewMessageScreen extends StatefulWidget {
  const NewMessageScreen({super.key});

  @override
  State<NewMessageScreen> createState() => _NewMessageScreenState();
}

class _NewMessageScreenState extends State<NewMessageScreen> with Loads {
  List<Json> _classes = [];
  List<Json> _people = [];
  String _search = '';
  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    super.dispose();
  }

  @override
  Future<VoidCallback> fetch() async {
    final contacts = asMap(await Api.instance.get('/contacts', {'q': _search}));
    return () {
      _classes = asMaps(contacts['classes']);
      _people = asMaps(contacts['people']);
    };
  }

  void _searchFor(String text) {
    _search = text.trim();
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 350), reload);
  }

  void _chat(ChatScreen chat) => Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => chat));

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'New Message',
        children: [
          SearchField(
            hint: Api.instance.isTeacher ? 'Search students or classes' : 'Search teachers and classmates',
            onChanged: _searchFor,
          ),
          ...content(() => [
                if (_classes.isEmpty && _people.isEmpty)
                  Note(_search.isEmpty ? 'Join or create a class to find people to write to.' : 'Nobody matches.', center: true),
                if (_classes.isNotEmpty) ...[
                  const SectionLabel('Classes'),
                  ListCard(
                    children: [
                      for (final c in _classes)
                        RowTile(
                          title: textOr(c['name']),
                          value: plural(asInt(c['students_count']) ?? 0, 'student'),
                          onTap: () => _chat(ChatScreen(schoolClass: c)),
                        ),
                    ],
                  ),
                ],
                if (_people.isNotEmpty) ...[
                  SectionLabel(Api.instance.isTeacher ? 'Students' : 'People'),
                  ListCard(
                    children: [
                      for (final p in _people)
                        RowTile(
                          leading: Avatar(name: p['name'], url: p['avatar_url'], size: 38),
                          title: textOr(p['name']),
                          subtitle: p['role'] == 'teacher' ? 'Teacher' : null,
                          onTap: () => _chat(ChatScreen(person: p)),
                        ),
                    ],
                  ),
                ],
              ]),
        ],
      );
}
