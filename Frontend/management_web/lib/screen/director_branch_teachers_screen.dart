import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorBranchTeachersScreen extends StatelessWidget {
  const DirectorBranchTeachersScreen({super.key});

  static const _tabs = [
    'Overview',
    'Teachers',
    'Students',
    'Finance',
    'Permissions',
  ];

  static const _teachers = [
    (
      initials: 'MC',
      name: 'Ms. Chen',
      subject: 'Mathematics',
      classes: '5',
      attendance: '98%',
      status: 'Active',
    ),
    (
      initials: 'MD',
      name: 'Mr. Davis',
      subject: 'Physics',
      classes: '4',
      attendance: '96%',
      status: 'Active',
    ),
    (
      initials: 'MR',
      name: 'Mrs. Reynolds',
      subject: 'History',
      classes: '4',
      attendance: '—',
      status: 'On leave',
    ),
  ];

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
              final selected = tab == 'Teachers';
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
                const Text(
                  'Teachers in Phnom Penh Central',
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
                        'TEACHER',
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
                        'ATTENDANCE',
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
                ..._teachers.map((t) {
                  final onLeave = t.status == 'On leave';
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
                                      t.initials,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: DirectorColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    t.name,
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
                              flex: 2,
                              child: Text(
                                t.subject,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                t.classes,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                t.attendance,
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
                                  text: t.status,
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