import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorStaffScreen extends StatefulWidget {
  const DirectorStaffScreen({super.key});

  @override
  State<DirectorStaffScreen> createState() => _DirectorStaffScreenState();
}

class _DirectorStaffScreenState extends State<DirectorStaffScreen> {
  String _selectedBranch = 'All branches 118';

  static const _filters = [
    'All branches 118',
    'Phnom Penh Central 36',
    'Siem Reap 30',
    'Battambang 27',
    'Sihanoukville 25',
  ];

  static const _staff = [
    (
      initials: 'MC',
      name: 'Ms. Chen',
      branch: 'Phnom Penh Central',
      subject: 'Mathematics',
      classes: 5,
      status: 'Active',
    ),
    (
      initials: 'MD',
      name: 'Mr. Davis',
      branch: 'Phnom Penh Central',
      subject: 'Physics',
      classes: 4,
      status: 'Active',
    ),
    (
      initials: 'MR',
      name: 'Mrs. Reynolds',
      branch: 'Phnom Penh Central',
      subject: 'History',
      classes: 4,
      status: 'On leave',
    ),
    (
      initials: 'DA',
      name: 'Dr. Aris',
      branch: 'Siem Reap',
      subject: 'Biology',
      classes: 3,
      status: 'Active',
    ),
    (
      initials: 'MS',
      name: 'Mrs. Smith',
      branch: 'Battambang',
      subject: 'Calculus',
      classes: 3,
      status: 'Active',
    ),
    (
      initials: 'MK',
      name: 'Mrs. Kanhna',
      branch: 'Sihanoukville',
      subject: 'Biology',
      classes: 4,
      status: 'Active',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _staff.where((s) {
      if (_selectedBranch.startsWith('All')) return true;
      return _selectedBranch.startsWith(s.branch);
    }).toList();

    return DirectorShell(
      activeNav: 'Staff',
      title: 'Staff',
      subtitle: '118 teachers across 4 branches',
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
          'Add staff',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _filters.map((filter) {
              final selected = _selectedBranch == filter;
              return GestureDetector(
                onTap: () => setState(() => _selectedBranch = filter),
                child: Container(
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
                    filter,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : DirectorColors.textDark,
                    ),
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
                const Text(
                  'All staff',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        'NAME',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        'BRANCH',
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
                        'SUBJECT',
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
                        'CLASSES',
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
                        'STATUS',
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
                ...filtered.map((s) {
                  final onLeave = s.status == 'On leave';
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: DirectorColors.chipBlueBg,
                                    child: Text(
                                      s.initials,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: DirectorColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    s.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: DirectorColors.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                s.branch,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                s.subject,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${s.classes}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: DirectorPill(
                                  text: s.status,
                                  bgColor: onLeave
                                      ? DirectorColors.amberBg
                                      : DirectorColors.greenBg,
                                  textColor: onLeave
                                      ? DirectorColors.amberText
                                      : DirectorColors.greenText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 10, color: DirectorColors.divider),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}