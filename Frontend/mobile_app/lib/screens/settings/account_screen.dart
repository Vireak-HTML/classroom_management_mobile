import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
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

  @override
  AppTab get tab => AppTab.account;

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
      unread.update(notifications: notifications);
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
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([Api.instance, unread]),
        builder: (context, _) => _page(context),
      );

  Widget _page(BuildContext context) {
    final user = Api.instance.user ?? const <String, dynamic>{};
    return AppPage(
      title: 'Account',
      tab: tab,
      onRefresh: reload,
      children: [
        ProfileCard(
          user,
          detail: joinText([
            Api.instance.isTeacher ? 'Teacher' : 'Student ${textOr(user['student_code'])}',
            ownEmail(user),
          ]),
          action: AppButton('Edit profile', compact: true, onPressed: () => push<void>(context, const EditProfileScreen())),
        ),
        // The rest of the page still works when these can't load.
        if (loaded) EvenRow(children: [for (final (value, label) in _stats) StatTile(value: value, label: label)]),
        ListCard(
          children: [
            RowTile(
              title: 'Notifications',
              value: unread.news > 0 ? '${unread.news} new' : null,
              onTap: () => open<void>(const NotificationsScreen()),
            ),
            RowTile(title: 'Settings', onTap: () => push<void>(context, const SettingsScreen())),
            RowTile(title: 'Help & support', onTap: () => push<void>(context, const HelpSupportScreen())),
          ],
        ),
        ListCard(children: [RowTile(title: 'Sign out', titleColor: context.colors.danger, onTap: _signOut)]),
      ],
    );
  }
}
