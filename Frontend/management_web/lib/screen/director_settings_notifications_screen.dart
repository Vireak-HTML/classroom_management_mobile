import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorSettingsNotificationsScreen extends StatefulWidget {
  const DirectorSettingsNotificationsScreen({super.key});

  @override
  State<DirectorSettingsNotificationsScreen> createState() =>
      _DirectorSettingsNotificationsScreenState();
}

class _DirectorSettingsNotificationsScreenState
    extends State<DirectorSettingsNotificationsScreen> {
  static const _sections = [
    'School profile',
    'Academic year',
    'Grading scale',
    'Notifications',
    'Security',
  ];

  final List<({String label, bool enabled})> _prefs = [
    (label: 'Email me when a branch sends a request', enabled: true),
    (label: 'Daily school summary', enabled: true),
    (label: 'Alert when branch attendance drops below 92%', enabled: true),
    (label: 'Alert when fees are overdue', enabled: false),
  ];

  late List<bool> _values;

  @override
  void initState() {
    super.initState();
    _values = _prefs.map((p) => p.enabled).toList();
  }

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
                    final selected = section == 'Notifications';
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
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notifications',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DirectorColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(_prefs.length, (i) {
                    final checked = _values[i];
                    return Column(
                      children: [
                        InkWell(
                          onTap: () => setState(() => _values[i] = !checked),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _prefs[i].label,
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
                                    color: checked
                                        ? DirectorColors.primaryBlue
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: checked
                                          ? DirectorColors.primaryBlue
                                          : DirectorColors.textMuted,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: checked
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
                        ),
                        if (i < _prefs.length - 1)
                          const Divider(
                            height: 1,
                            color: DirectorColors.divider,
                          ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}