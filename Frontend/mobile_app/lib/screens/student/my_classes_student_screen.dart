import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/main_shell.dart';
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
  int get tab => classesTab;

  @override
  Future<VoidCallback> fetch() async {
    final [classes, announcements] = await Future.wait([Api.instance.get('/classes'), Api.instance.get('/announcements')]);
    final sorted = asMaps(classes).where((c) => !asBool(c['is_archived'])).toList()
      ..sort((a, b) => (clockMinutes(a['starts_at']) ?? 9999).compareTo(clockMinutes(b['starts_at']) ?? 9999));
    return () {
      _classes = sorted;
      _news = asMaps(announcements).where((a) => !asBool(a['is_read'])).firstOrNull;
    };
  }

  Future<void> _join() async {
    final joined = await showSheet<Json>(context, title: 'Join a class', builder: (_) => const _JoinForm());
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
      logo: Icons.school_outlined,
      onRefresh: reload,
      fab: AppFab(tooltip: 'Join a class', onPressed: _join),
      children: content(() => [
            if (_news != null) _newsCard(_news!),
            if (_classes.isEmpty)
              EmptyNote(
                'Ask your teacher for the class code, then enter it here.',
                title: 'No classes yet',
                icon: Icons.school_outlined,
                action: AppButton('Join a class', compact: true, onPressed: _join),
              )
            else
              SectionTitle(
                today.isEmpty ? 'No classes today' : 'Today',
                subtitle: today.isEmpty ? 'Your other classes are below.' : '${plural(today.length, 'class', 'classes')} today',
              ),
            for (final c in today) _card(c, now),
            if (others.isNotEmpty) ...[
              if (today.isNotEmpty) const SectionTitle('Other classes'),
              for (final c in others) _card(c, null),
            ],
          ]),
    );
  }

  Widget _newsCard(Json news) => AppCard(
        color: context.colors.primaryContainer,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'NEW',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.colors.primaryText),
            ),
            const SizedBox(height: 8),
            Text(
              textOr(news['title']),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: context.colors.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              textOr(news['message']),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, height: 1.4, color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            AppButton('Read details', compact: true, onPressed: () => open<void>(AnnouncementScreen(id: asInt(news['id'])!))),
          ],
        ),
      );

  /// [now] is null for a class that doesn't meet today. Without an end time nobody can say if a
  /// class that has started is still going on, so it gets no label.
  Widget _card(Json c, DateTime? now) {
    final time = timeRange(c['starts_at'], c['ends_at']);
    final minutes = now == null ? null : now.hour * 60 + now.minute;
    final starts = clockMinutes(c['starts_at']);
    final ends = clockMinutes(c['ends_at']);
    final (label, tone) = minutes == null || starts == null
        ? (null, Tone.info)
        : minutes < starts
            ? ('Upcoming', Tone.warning)
            : ends == null
                ? (null, Tone.info)
                : minutes >= ends
                    ? ('Finished', Tone.neutral)
                    : ('Ongoing', Tone.success);
    final days = c['repeat_days'] is List ? (c['repeat_days'] as List).join(', ') : '';
    void openClass() => open<void>(ClassDetailsStudentScreen(id: asInt(c['id'])!));
    return AppCard(
      accent: classColor(c['color']),
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      onTap: openClass,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (label != null) Pill(label, tone: tone),
              if (time.isNotEmpty || days.isNotEmpty)
                Note(now == null ? [days, time].where((t) => t.isNotEmpty).join(' · ') : time),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            textOr(c['name']),
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w500, color: context.colors.onSurface),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Note([textOr(asMap(c['teacher'])['name']), textOr(c['room'])].where((t) => t.isNotEmpty).join(' · ')),
              ),
              const SizedBox(width: 8),
              AppButton(
                label == 'Ongoing' ? 'Enter class' : 'Class page',
                secondary: label != 'Ongoing',
                compact: true,
                onPressed: openClass,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JoinForm extends StatefulWidget {
  const _JoinForm();

  @override
  State<_JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends State<_JoinForm> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_code.text.trim().isEmpty) return setState(() => _problem = 'Enter the code from your teacher.');
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final joined = asMap(await Api.instance.post('/classes/join', {'class_code': _code.text.trim()}));
      if (mounted) Navigator.pop(context, joined);
    } on Exception catch (e) {
      if (mounted) setState(() => _problem = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppField(
            controller: _code,
            label: 'Class code',
            hint: 'e.g. ABC-123',
            capitals: TextCapitalization.characters,
            action: TextInputAction.done,
            onSubmitted: _join,
          ),
          if (_problem != null) ...[
            const SizedBox(height: 10),
            Text(_problem!, style: TextStyle(fontSize: 13, color: context.colors.danger)),
          ],
          const SizedBox(height: 18),
          AppButton('Join class', busy: _busy, onPressed: _join),
        ],
      );
}
