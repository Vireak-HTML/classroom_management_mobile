import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorSettingsSecurityScreen extends StatefulWidget {
  const DirectorSettingsSecurityScreen({super.key});

  @override
  State<DirectorSettingsSecurityScreen> createState() =>
      _DirectorSettingsSecurityScreenState();
}

class _DirectorSettingsSecurityScreenState
    extends State<DirectorSettingsSecurityScreen> {
  bool _requireTwoStep = true;
  bool _autoSignOut = true;

  static const _sections = [
    'School profile',
    'Academic year',
    'Grading scale',
    'Notifications',
    'Security',
  ];

  static const _sessions = [
    (
      device: 'Chrome on Mac',
      note: ' (this device)',
      location: 'Phnom Penh',
      lastActive: 'Now',
    ),
    (
      device: 'Safari on iPhone',
      note: '',
      location: 'Phnom Penh',
      lastActive: '2 days ago',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Settings',
      title: 'Settings',
      subtitle: 'School-wide preferences',
      headerAction: ElevatedButton(
        onPressed: () {},
        style: ElevatedButton.styleFrom(
          backgroundColor: DirectorColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: const Text(
          'Save changes',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 1,
            child: DirectorCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 8, bottom: 12),
                    child: Text(
                      'Settings',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: DirectorColors.textDark,
                      ),
                    ),
                  ),
                  ..._sections.map((section) {
                    final selected = section == 'Security';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? DirectorColors.primaryBlue
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          section,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w500,
                            color: selected
                                ? Colors.white
                                : DirectorColors.textDark,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            flex: 3,
            child: Column(
              children: [
                DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Security',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildToggleRow(
                        'Require two-step verification for Branch Managers',
                        _requireTwoStep,
                        (v) => setState(() => _requireTwoStep = v),
                      ),
                      const Divider(height: 1, color: DirectorColors.divider),
                      _buildToggleRow(
                        'Sign out automatically after 30 minutes',
                        _autoSignOut,
                        (v) => setState(() => _autoSignOut = v),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DirectorColors.chipBlueBg,
                          foregroundColor: DirectorColors.primaryBlue,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Change password',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                DirectorCard(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Active sessions',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: DirectorColors.textDark,
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DirectorColors.chipBlueBg,
                              foregroundColor: DirectorColors.primaryBlue,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Sign out of all devices',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              'DEVICE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: DirectorColors.textMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              'LOCATION',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: DirectorColors.textMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              'LAST ACTIVE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: DirectorColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 18, color: DirectorColors.divider),
                      ..._sessions.map((s) {
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: RichText(
                                      text: TextSpan(
                                        text: s.device,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: DirectorColors.textDark,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: s.note,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w400,
                                              color: DirectorColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      s.location,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: DirectorColors.textDark,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      s.lastActive,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: DirectorColors.textDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(
                              height: 8,
                              color: DirectorColors.divider,
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleRow(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: DirectorColors.textDark,
                ),
              ),
            ),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: value ? DirectorColors.primaryBlue : Colors.white,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: value
                      ? DirectorColors.primaryBlue
                      : DirectorColors.textMuted,
                  width: 1.5,
                ),
              ),
              child: value
                  ? const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 14,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}