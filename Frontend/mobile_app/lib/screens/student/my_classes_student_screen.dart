import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import '../shared/announcement_screen.dart';
import 'class_details_student_screen.dart';

class MyClassesStudentScreen extends StatefulWidget {
  const MyClassesStudentScreen({super.key});

  @override
  State<MyClassesStudentScreen> createState() => _MyClassesStudentScreenState();
}

class _MyClassesStudentScreenState extends State<MyClassesStudentScreen> with Loads {
  List<Json> _classes = [];
  Json? _news;

  @override
  AppTab get tab => AppTab.classes;

  @override
  Future<VoidCallback> fetch() async {
    final [classes, announcements] = await Future.wait([Api.instance.get('/classes'), Api.instance.get('/announcements')]);
    return () {
      _classes = byStartTime(classes).where((c) => !asBool(c['is_archived'])).toList();
      _news = asMaps(announcements).where((a) => !asBool(a['is_read'])).firstOrNull;
    };
  }

  Future<void> _join() async {
    final joined = await showSheet<Json>(context, title: 'Join a class', isForm: true, builder: (_) => const _JoinForm());
    if (joined == null || !mounted) return;
    showMessage(context, 'You joined ${joined['name']}.');
    await reload(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = _classes.where((c) => meetsOn(c, now)).toList();
    final others = _classes.where((c) => !today.contains(c)).toList();
    return AppPage(
      title: 'My Classes',
      tab: tab,
      onRefresh: reload,
      fab: AppFab('Join a class', onPressed: _join),
      children: content(() => [
            if (_news != null) _newsCard(_news!),
            if (_classes.isEmpty)
              const EmptyNote(
                'Ask your teacher for the class code, then enter it here.',
                title: 'No classes yet',
                icon: Icons.school_outlined,
              )
            else
              SectionTitle(
                today.isEmpty ? 'No classes today' : 'Today',
                subtitle: today.isEmpty ? 'Your other classes are below.' : plural(today.length, 'class', 'classes'),
              ),
            for (final c in today) _card(c, now),
            if (others.isNotEmpty) ...[
              if (today.isNotEmpty) const SectionTitle('Other classes'),
              for (final c in others) _card(c),
            ],
          ]),
    );
  }

  Widget _newsCard(Json news) => AppCard(
        color: context.colors.primaryContainer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.xs,
          children: [
            Text('New from your school', style: context.text.labelMedium!.copyWith(color: context.colors.primaryText)),
            Text(textOr(news['title']), style: context.text.titleMedium),
            Note(textOr(news['message']), maxLines: 2),
            const SizedBox(height: Space.xs),
            AppButton(
              'Read details',
              compact: true,
              onPressed: () => open<void>(AnnouncementScreen(id: asInt(news['id'])!)),
            ),
          ],
        ),
      );

  /// [now] is null for a class that doesn't meet today.
  Widget _card(Json c, [DateTime? now]) => ClassCard(
        c,
        today: now != null,
        status: now == null ? null : _statusAt(c, now.hour * 60 + now.minute),
        detail: joinText([asMap(c['teacher'])['name'], c['room']]),
        onTap: () => open<void>(ClassDetailsStudentScreen(id: asInt(c['id'])!)),
      );

  /// Without an end time nobody can say if a class that has started is still going on.
  static (String, Tone)? _statusAt(Json c, int minutes) => switch ((clockMinutes(c['starts_at']), clockMinutes(c['ends_at']))) {
        (null, _) => null,
        (final starts?, _) when minutes < starts => ('Upcoming', Tone.info),
        (_, null) => null,
        (_, final ends?) => minutes < ends ? ('Ongoing', Tone.success) : ('Finished', Tone.neutral),
      };
}

/// Closes with the class that was joined.
class _JoinForm extends StatefulWidget {
  const _JoinForm();

  @override
  State<_JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends State<_JoinForm> with Busy {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    Json? joined;
    final ok = await send(
      () async => joined = asMap(await Api.instance.post('/classes/join', {'class_code': _code.text.trim()})),
    );
    if (ok && mounted) Navigator.pop(context, joined);
  }

  @override
  Widget build(BuildContext context) => SheetForm(
        action: 'Join class',
        onSubmit: _join,
        busy: busy,
        problem: problem,
        children: [
          AppField(
            controller: _code,
            label: 'Class code',
            hint: 'e.g. ABC-123',
            check: need('Enter the code from your teacher.'),
            capitals: TextCapitalization.characters,
            last: true,
          ),
        ],
      );
}
