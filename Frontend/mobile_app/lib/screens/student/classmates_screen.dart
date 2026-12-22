import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import '../message/chat_screen.dart';

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

class ClassmatesScreen extends StatefulWidget {
  const ClassmatesScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<ClassmatesScreen> createState() => _ClassmatesScreenState();
}

class _ClassmatesScreenState extends State<ClassmatesScreen> with Loads, Busy {
  List<Json> _students = [];
  List<Json> _groups = [];
  String _search = '';

  String get _path => '/classes/${widget.schoolClass['id']}';

  @override
  Future<VoidCallback> fetch() async {
    final [students, groups] = await Future.wait([
      Api.instance.get('$_path/students'),
      Api.instance.get('$_path/study-groups'),
    ]);
    return () {
      _students = asMaps(asMap(students)['students']).where((s) => asInt(s['id']) != Api.instance.userId).toList();
      _groups = asMaps(groups);
    };
  }

  Future<void> _toggle(Json group) => run(() async {
        final path = '/study-groups/${group['id']}/join';
        asBool(group['joined']) ? await Api.instance.delete(path) : await Api.instance.post(path);
        await reload(quiet: true);
      });

  Future<void> _newGroup() async {
    final group = await showSheet<Json>(context, title: 'New study group', builder: (_) => const _GroupForm());
    if (group == null) return;
    await run(() async {
      await Api.instance.post('$_path/study-groups', group);
      await reload(quiet: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _students.where((s) => '${s['name']}'.toLowerCase().contains(_search)).toList();
    return AppPage(
      title: 'Classmates',
      onRefresh: reload,
      children: content(() => [
            SearchField(hint: 'Search classmates', onChanged: (v) => setState(() => _search = v.toLowerCase())),
            SectionLabel('Study groups', action: LinkButton('New group +', onPressed: busy ? null : _newGroup)),
            if (_groups.isEmpty) const Note('No study groups yet. Start one and your classmates can join.'),
            for (final g in _groups)
              AppCard(
                padding: EdgeInsets.zero,
                child: RowTile(
                  title: textOr(g['name']),
                  subtitle: '${plural(asInt(g['members_count']) ?? 0, 'member')}'
                      '${g['meets_on'] == null ? '' : ' · meets ${g['meets_on']}s'}',
                  trailing: AppButton(
                    asBool(g['joined']) ? 'Leave' : 'Join',
                    compact: true,
                    secondary: asBool(g['joined']),
                    onPressed: busy ? null : () => _toggle(g),
                  ),
                ),
              ),
            SectionLabel('Classmates · ${_students.length}'),
            if (shown.isEmpty)
              Note(_students.isEmpty ? 'Nobody else has joined yet.' : 'No classmate matches.')
            else
              ListCard(
                children: [
                  for (final s in shown)
                    RowTile(
                      leading: Avatar(name: s['name'], url: s['avatar_url']),
                      title: textOr(s['name']),
                      trailing: AppButton(
                        'Message',
                        compact: true,
                        secondary: true,
                        onPressed: () => push<void>(context, ChatScreen(person: s)),
                      ),
                    ),
                ],
              ),
          ]),
    );
  }
}

class _GroupForm extends StatefulWidget {
  const _GroupForm();

  @override
  State<_GroupForm> createState() => _GroupFormState();
}

class _GroupFormState extends State<_GroupForm> {
  final _name = TextEditingController();
  String? _day;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppField(
            controller: _name,
            label: 'Name',
            hint: 'e.g. Lab partners',
            capitals: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          FieldLabel(
            'Meets on (optional)',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final day in _days)
                  ChoicePill(
                    day.substring(0, 3),
                    selected: _day == day,
                    onTap: () => setState(() => _day = _day == day ? null : day),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppButton(
            'Create group',
            onPressed: _name.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, <String, dynamic>{'name': _name.text.trim(), 'meets_on': _day}),
          ),
        ],
      );
}
