import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/fields.dart';
import '../notifications/browser_note.dart';
import 'settings_api.dart';
import 'settings_page.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> with ApiScreen {
  static const _options = [
    (key: 'branch_request_email', label: 'Email me when a branch sends a request', byDefault: true),
    (key: 'daily_summary', label: 'Daily school summary', byDefault: true),
    (key: 'low_attendance_alert', label: 'Alert when branch attendance drops below 92%', byDefault: true),
    (key: 'overdue_fees_alert', label: 'Alert when fees are overdue', byDefault: false),
  ];

  Map<String, dynamic> _preferences = {};

  @override
  Future<VoidCallback> fetch() async {
    final user = await ApiService.instance.me();
    return () => _preferences = asMap(user['notification_preferences']);
  }

  bool _isOn(({String key, String label, bool byDefault}) o) =>
      _preferences.containsKey(o.key) ? asBool(_preferences[o.key]) : o.byDefault;

  // Other keys, such as the ones the mobile app saves, are sent back unchanged.
  void _save() => submit(
        () => ApiService.instance.updatePreferences(
          notificationPreferences: {
            ..._preferences,
            for (final o in _options) o.key: _isOn(o),
          },
        ),
        success: 'Notification settings saved.',
      );

  @override
  Widget build(BuildContext context) => SettingsPage(
        path: '/director/settings/notifications',
        child: content(
          () => AppSection(
            title: 'Notifications',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrowserNote(padding: EdgeInsets.only(bottom: 14), sayWhenOn: true),
                for (final o in _options) ...[
                  AppCheckRow(
                    label: o.label,
                    value: _isOn(o),
                    onChanged: (v) => setState(() => _preferences = {..._preferences, o.key: v}),
                  ),
                  const Divider(),
                ],
                const SizedBox(height: 18),
                AppButton('Save changes', busy: busy, onPressed: _save),
              ],
            ),
          ),
        ),
      );
}
