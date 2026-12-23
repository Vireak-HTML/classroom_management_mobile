import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorSettingsNotificationsScreen extends StatefulWidget {
  const DirectorSettingsNotificationsScreen({super.key});

  @override
  State<DirectorSettingsNotificationsScreen> createState() => _DirectorSettingsNotificationsScreenState();
}

class _DirectorSettingsNotificationsScreenState extends State<DirectorSettingsNotificationsScreen>
    with ApiScreen {
  static const List<({String key, String label, bool byDefault})> _options = [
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
  Future<void> _save() => submit(
        () => ApiService.instance.updatePreferences(
          notificationPreferences: {
            ..._preferences,
            for (final o in _options) o.key: _isOn(o),
          },
        ),
        success: 'Notification settings saved.',
      );

  @override
  Widget build(BuildContext context) {
    return DirectorSettingsPage(
      section: 'Notifications',
      onSave: busy || loading || error != null ? null : _save,
      child: content(
        () => DirectorCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DirectorHeading('Notifications'),
              const SizedBox(height: 12),
              for (var i = 0; i < _options.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: DirectorColors.divider),
                DirectorCheckRow(
                  label: _options[i].label,
                  value: _isOn(_options[i]),
                  onChanged: (v) => setState(() => _preferences = {..._preferences, _options[i].key: v}),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
