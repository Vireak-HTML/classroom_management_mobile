import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorBranchStudentsScreen extends StatelessWidget {
  const DirectorBranchStudentsScreen({super.key});

  static const _tabs = [
    'Overview',
    'Teachers',
    'Students',
    'Finance',
    'Permissions',
  ];

  static const _students = [
    (
      initials: 'AA',
      name: 'Avery Anderson',
      grade: 'Grade 11',
      attendance: '95%',
      avgGrade: '96.4%',
      status: 'On track',
    ),
    (
      initials: 'LV',
      name: 'Ly Vothana',
      grade: 'Grade 10',
      attendance: '94%',
      avgGrade: '91.0%',
      status: 'On track',
    ),
    (
      initials: 'NP',
      name: 'Nysa Pich',
      grade: 'Grade 12',
      attendance: '97%',
      avgGrade: '92.0%',
      status: 'On track',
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
              final selected = tab == 'Students';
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
                  'Students in Phnom Penh Central',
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
                        'STUDENT',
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
                        'GRADE LEVEL',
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
                        'AVG GRADE',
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
                ..._students.map((s) {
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
                              flex: 2,
                              child: Text(
                                s.grade,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                s.attendance,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                s.avgGrade,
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
                                  bgColor: DirectorColors.greenBg,
                                  textColor: DirectorColors.greenText,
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