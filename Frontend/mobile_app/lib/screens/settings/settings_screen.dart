import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import 'appearance_screen.dart';
import 'change_password_screen.dart';
import 'terms_privacy_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with Busy {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = info.version);
    });
  }

  Future<void> _notify(String key, bool on) async {
    final before = asMap(Api.instance.user?['notification_preferences']);
    final after = {...before, key: on};
    Api.instance.updateUser({'notification_preferences': after});
    final ok = await run(() => Api.instance.patch('/account/preferences', {'notification_preferences': after}));
    if (!ok) Api.instance.updateUser({'notification_preferences': before});
  }

  Future<void> _signOutEverywhere() async {
    final sure = await confirm(
      context,
      title: 'Sign out of all devices?',
      message: 'This phone is signed out too. Use this if you lost a phone or used a shared computer.',
      action: 'Sign out',
    );
    if (sure) await run(Api.instance.signOutEverywhere);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Api.instance,
        builder: (context, _) {
          final user = Api.instance.user ?? const <String, dynamic>{};
          final choices = asMap(user['notification_preferences']);
          return AppPage(
            title: 'Settings',
            children: [
              // Only students get these two.
              if (!Api.instance.isTeacher) ...[
                const SectionLabel('Notifications'),
                ListCard(
                  children: [
                    for (final (key, title) in const [
                      ('assignment_due_reminders', 'Assignment due reminders'),
                      ('attendance_alerts', 'Attendance alerts'),
                    ])
                      SwitchRow(
                        title: title,
                        value: choices[key] == null || asBool(choices[key]),
                        onChanged: busy ? null : (on) => _notify(key, on),
                      ),
                  ],
                ),
              ],
              const SectionLabel('Preferences'),
              ListCard(
                children: [
                  const RowTile(title: 'Language', value: 'English'),
                  RowTile(
                    title: 'Appearance',
                    value: themeNames[user['appearance']] ?? 'Light',
                    onTap: () => push<void>(context, const AppearanceScreen()),
                  ),
                ],
              ),
              const SectionLabel('Privacy & security'),
              ListCard(
                children: [
                  RowTile(title: 'Change password', onTap: () => push<void>(context, const ChangePasswordScreen())),
                  const RowTile(title: 'Two-step verification', value: 'Not available yet'),
                  RowTile(title: 'Sign out of all devices', onTap: busy ? null : _signOutEverywhere),
                ],
              ),
              const SectionLabel('About'),
              ListCard(
                children: [
                  RowTile(title: 'Terms & privacy', onTap: () => push<void>(context, const TermsPrivacyScreen())),
                  RowTile(title: 'Version', value: _version),
                ],
              ),
            ],
          );
        },
      );
}
