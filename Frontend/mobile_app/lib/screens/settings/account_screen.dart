import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/main_shell.dart';
import '../../widgets/ui.dart';
import '../message/notifications_screen.dart';
import 'edit_profile_screen.dart';
import 'help_support_screen.dart';
import 'settings_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> with Loads {
  List<(String, String)> _stats = [];
  int _news = 0;

  @override
  int get tab => accountTab;

  @override
  Future<VoidCallback> fetch() async {
    final api = Api.instance;
    final [classes, work, notifications] = await Future.wait([
      api.get('/classes'),
      api.get(api.isTeacher ? '/assignments/summary' : '/assignments'),
      api.get('/notifications'),
    ]);
    final active = asMaps(classes).where((c) => !asBool(c['is_archived'])).length;
    final List<(String, String)> stats;
    if (api.isTeacher) {
      final summary = asMap(work);
      stats = [('$active', 'Classes'), ('${summary['to_grade'] ?? 0}', 'To grade'), ('${summary['graded'] ?? 0}', 'Graded')];
    } else {
      final statuses = asMaps(work).map(workStatus).toList();
      stats = [
        ('$active', 'Classes'),
        ('${statuses.where((s) => s == 'to_do').length}', 'To do'),
        ('${statuses.where((s) => s == 'missing').length}', 'Overdue'),
      ];
    }
    return () {
      _stats = stats;
      _news = asMaps(notifications).where((n) => n['read_at'] == null).length;
    };
  }

  Future<void> _signOut() async {
    if (await confirm(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again to see your classes.',
      action: 'Sign out',
    )) {
      await Api.instance.signOut();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Api.instance, builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final user = Api.instance.user ?? const <String, dynamic>{};
    final c = context.colors;
    return AppPage(
      title: 'Account',
      logo: Icons.person_outline,
      onRefresh: reload,
      children: [
        AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SelfAvatar(size: 68),
              const SizedBox(height: 14),
              Text(
                textOr(user['name']),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: c.onSurface),
              ),
              const SizedBox(height: 6),
              Note(
                [
                  Api.instance.isTeacher ? 'Teacher' : 'Student ${textOr(user['student_code'])}'.trim(),
                  ownEmail(user),
                ].where((t) => t.isNotEmpty).join(' · '),
                center: true,
              ),
              const SizedBox(height: 16),
              AppButton('Edit profile', compact: true, onPressed: () => push<void>(context, const EditProfileScreen())),
            ],
          ),
        ),
        // The rest of the page still works when these can't load.
        if (loaded) EvenRow(children: [for (final (value, label) in _stats) StatTile(value: value, label: label)]),
        ListCard(
          children: [
            RowTile(
              title: 'Notifications',
              value: _news > 0 ? '$_news new' : null,
              onTap: () => open<void>(const NotificationsScreen()),
            ),
            RowTile(title: 'Settings', onTap: () => push<void>(context, const SettingsScreen())),
            RowTile(title: 'Help & support', onTap: () => push<void>(context, const HelpSupportScreen())),
          ],
        ),
        ListCard(children: [RowTile(title: 'Sign out', titleColor: c.danger, onTap: _signOut)]),
      ],
    );
  }
}
