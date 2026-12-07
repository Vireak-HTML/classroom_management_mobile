import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorBranchPermissionsScreen extends StatefulWidget {
  const DirectorBranchPermissionsScreen({super.key});

  @override
  State<DirectorBranchPermissionsScreen> createState() =>
      _DirectorBranchPermissionsScreenState();
}

class _DirectorBranchPermissionsScreenState
    extends State<DirectorBranchPermissionsScreen> {
  static const _tabs = [
    'Overview',
    'Teachers',
    'Students',
    'Finance',
    'Permissions',
  ];

  final List<({String label, bool enabled})> _permissions = [
    (label: 'Manage teachers and staff', enabled: true),
    (label: 'Manage students and enrollment', enabled: true),
    (label: 'Create classes and schedules', enabled: true),
    (label: 'View finance', enabled: true),
    (label: 'Send announcements', enabled: true),
    (label: 'Export reports', enabled: false),
  ];

  late List<bool> _values;

  @override
  void initState() {
    super.initState();
    _values = _permissions.map((p) => p.enabled).toList();
  }

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Branches',
      title: 'Phnom Penh Central',
      subtitle: 'Branches / Phnom Penh Central',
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
          'View as Branch Manager',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: _tabs.map((tab) {
              final selected = tab == 'Permissions';
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: selected ? DirectorColors.primaryBlue : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: selected
                      ? null
                      : Border.all(color: DirectorColors.inputBorder),
                ),
                child: Text(
                  tab,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : DirectorColors.textDark,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'What Branch Manager A can do here',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: DirectorColors.textDark,
                      ),
                    ),
                    DirectorPill(
                      text: 'Overrides the default role',
                      bgColor: DirectorColors.amberBg,
                      textColor: DirectorColors.amberText,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...List.generate(_permissions.length, (i) {
                  final checked = _values[i];
                  return Column(
                    children: [
                      InkWell(
                        onTap: () => setState(() => _values[i] = !checked),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _permissions[i].label,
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
                      if (i < _permissions.length - 1)
                        const Divider(height: 1, color: DirectorColors.divider),
                    ],
                  );
                }),
                const SizedBox(height: 18),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DirectorColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Save permissions',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _values =
                              _permissions.map((p) => p.enabled).toList();
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DirectorColors.chipBlueBg,
                        foregroundColor: DirectorColors.primaryBlue,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Reset to default',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}