import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import '../message/chat_screen.dart';

/// The days a study group can meet on, as the API stores them.
const _days = {
  'Monday': 'Mon',
  'Tuesday': 'Tue',
  'Wednesday': 'Wed',
  'Thursday': 'Thu',
  'Friday': 'Fri',
  'Saturday': 'Sat',
  'Sunday': 'Sun',
};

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
    final made = await showSheet<bool>(
      context,
      title: 'New study group',
      isForm: true,
      builder: (_) => _GroupForm(path: '$_path/study-groups'),
    );
    if ((made ?? false) && mounted) await reload(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final shown = _students.where((s) => matches(_search, [s['name']])).toList();
    return AppPage(
      title: 'Classmates',
      subtitle: textOr(widget.schoolClass['name']),
      onRefresh: reload,
      children: content(() => [
            SectionTitle('Study groups', action: LinkButton('New group', icon: Icons.add, onPressed: _newGroup)),
            if (_groups.isEmpty)
              const Note('No study groups yet. Start one and your classmates can join.')
            else
              ListCard(children: [for (final g in _groups) _groupRow(g)]),
            SectionTitle('Classmates', subtitle: plural(_students.length, 'person', 'people')),
            if (_students.isEmpty)
              const Note('Nobody else has joined yet.')
            else ...[
              SearchField(hint: 'Search classmates', onChanged: (v) => setState(() => _search = v)),
              if (shown.isEmpty)
                const Note('No classmate matches.', center: true)
              else
                ListCard(
                  children: [
                    for (final s in shown)
                      PersonTile(
                        s,
                        trailing: IconButton(
                          tooltip: 'Message ${s['name']}',
                          onPressed: () => push<void>(context, ChatScreen(person: s)),
                          icon: const Icon(Icons.chat_bubble_outline),
                        ),
                      ),
                  ],
                ),
            ],
          ]),
    );
  }

  Widget _groupRow(Json g) {
    final joined = asBool(g['joined']);
    return RowTile(
      title: textOr(g['name']),
      subtitle: joinText([
        plural(asInt(g['members_count']) ?? 0, 'member'),
        if (g['meets_on'] != null) 'meets ${g['meets_on']}s',
      ]),
      end: AppButton(
        joined ? 'Leave' : 'Join',
        compact: true,
        secondary: joined,
        onPressed: busy ? null : () => _toggle(g),
      ),
    );
  }
}

/// Closes with true after the group is made.
class _GroupForm extends StatefulWidget {
  const _GroupForm({required this.path});

  final String path;

  @override
  State<_GroupForm> createState() => _GroupFormState();
}

class _GroupFormState extends State<_GroupForm> with Busy {
  final _name = TextEditingController();
  String? _day;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (await send(() => Api.instance.post(widget.path, {'name': _name.text.trim(), 'meets_on': _day})) && mounted) {
      popWith(context, 'Study group created.', true);
    }
  }

  @override
  Widget build(BuildContext context) => SheetForm(
        action: 'Create group',
        onSubmit: _create,
        busy: busy,
        problem: problem,
        children: [
          AppField(
            controller: _name,
            label: 'Name',
            hint: 'e.g. Lab partners',
            check: need('Enter a name for the group.'),
            capitals: TextCapitalization.sentences,
            last: true,
          ),
          FieldLabel(
            'Meets on (optional)',
            child: ChoicePills(
              options: _days,
              selected: {?_day},
              onTap: (day) => setState(() => _day = _day == day ? null : day),
            ),
          ),
        ],
      );
}
