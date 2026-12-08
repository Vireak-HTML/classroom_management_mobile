import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushNotifications = true;
  bool _assignmentReminders = true;
  bool _attendanceAlerts = false;

  static const Color _bgColor = Color(0xFFF6F8FC);
  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _avatarBg = Color(0xFFD6E4FF);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _borderGray = Color(0xFF94A3B8);
  static const Color _dividerColor = Color(0xFFF1F5F9);


  String _settingsBase(BuildContext context) {
    final loc = GoRouterState.of(context).uri.toString();
    return loc.startsWith('/student') ? '/student/account/settings' : '/teacher/account/settings';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _buildSectionLabel('NOTIFICATIONS'),
                  _buildCard([
                    _buildCheckboxRow(
                      label: 'Push notifications',
                      value: _pushNotifications,
                      onChanged: (v) => setState(() => _pushNotifications = v),
                    ),
                    const Divider(height: 1, thickness: 1, color: _dividerColor),
                    _buildCheckboxRow(
                      label: 'Assignment due reminders',
                      value: _assignmentReminders,
                      onChanged: (v) =>
                          setState(() => _assignmentReminders = v),
                    ),
                    const Divider(height: 1, thickness: 1, color: _dividerColor),
                    _buildCheckboxRow(
                      label: 'Attendance alerts',
                      value: _attendanceAlerts,
                      onChanged: (v) => setState(() => _attendanceAlerts = v),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  _buildSectionLabel('PREFERENCES'),
                  _buildCard([
                    _buildNavRow(
                      label: 'Language',
                      trailing: 'English',
                      onTap: () => context.push('${_settingsBase(context)}/language'),
                    ),
                    const Divider(height: 1, thickness: 1, color: _dividerColor),
                    _buildNavRow(
                      label: 'Appearance',
                      trailing: 'Light',
                      onTap: () => context.push('${_settingsBase(context)}/appearance'),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  _buildSectionLabel('PRIVACY & SECURITY'),
                  _buildCard([
                    _buildNavRow(
                      label: 'Change password',
                      onTap: () => context.push('${_settingsBase(context)}/change-password'),
                    ),
                    const Divider(height: 1, thickness: 1, color: _dividerColor),
                    _buildNavRow(
                      label: 'Two-step verification',
                      trailing: 'Off',
                      onTap: () => context.push('${_settingsBase(context)}/two-step'),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  _buildSectionLabel('ABOUT'),
                  _buildCard([
                    _buildNavRow(
                      label: 'Terms & privacy',
                      onTap: () => context.push('${_settingsBase(context)}/terms-privacy'),
                    ),
                    const Divider(height: 1, thickness: 1, color: _dividerColor),
                    _buildNavRow(
                      label: 'Version',
                      trailing: '1.0.0',
                      onTap: () {},
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.chevron_left_rounded,
                color: _textDark,
                size: 24,
              ),
            ),
          ),
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: _avatarBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text(
              'MF',
              style: TextStyle(
                color: _primaryBlue,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: _textMuted,
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildCheckboxRow({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _textDark,
                ),
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: value ? _primaryBlue : Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: value ? _primaryBlue : _borderGray,
                  width: 1.6,
                ),
              ),
              child: value
                  ? const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 16,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavRow({
    required String label,
    String? trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _textDark,
                ),
              ),
            ),
            if (trailing != null) ...[
              Text(
                trailing,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: _textMuted,
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: _textMuted,
            ),
          ],
        ),
      ),
    );
  }
}