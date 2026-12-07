import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorStudentsScreen extends StatefulWidget {
  const DirectorStudentsScreen({super.key});

  @override
  State<DirectorStudentsScreen> createState() => _DirectorStudentsScreenState();
}

class _DirectorStudentsScreenState extends State<DirectorStudentsScreen> {
  String _selectedGrade = 'All branches';

  static const _filters = [
    'All branches',
    'Grade 7',
    'Grade 8',
    'Grade 9',
    'Grade 10',
    'Grade 11',
    'Grade 12',
  ];

  static const _students = [
    (
      initials: 'AA',
      name: 'Avery Anderson',
      branch: 'Phnom Penh Central',
      grade: 'Grade 11',
      attendance: '95%',
      avgGrade: '96.4%',
      status: 'On track',
    ),
    (
      initials: 'LV',
      name: 'Ly Vothana',
      branch: 'Phnom Penh Central',
      grade: 'Grade 10',
      attendance: '94%',
      avgGrade: '91.0%',
      status: 'On track',
    ),
    (
      initials: 'NP',
      name: 'Nysa Pich',
      branch: 'Phnom Penh Central',
      grade: 'Grade 12',
      attendance: '97%',
      avgGrade: '92.0%',
      status: 'On track',
    ),
    (
      initials: 'CK',
      name: 'Chloe Kim',
      branch: 'Siem Reap',
      grade: 'Grade 10',
      attendance: '82%',
      avgGrade: '74.2%',
      status: 'At risk',
    ),
    (
      initials: 'DM',
      name: 'Daniel Miller',
      branch: 'Battambang',
      grade: 'Grade 11',
      attendance: '93%',
      avgGrade: '91.0%',
      status: 'On track',
    ),
    (
      initials: 'BJ',
      name: 'Benjamin Jones',
      branch: 'Sihanoukville',
      grade: 'Grade 9',
      attendance: '96%',
      avgGrade: '88.1%',
      status: 'On track',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _students.where((s) {
      if (_selectedGrade == 'All branches') return true;
      return s.grade == _selectedGrade;
    }).toList();

    return DirectorShell(
      activeNav: 'Students',
      title: 'Students',
      subtitle: '2,480 across 4 branches',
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
          'Add student',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: DirectorKpiCard(
                  label: 'Enrolled',
                  value: '2,480',
                  delta: '+3.2%',
                  deltaContext: 'vs last term',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'New this term',
                  value: '112',
                  delta: '+9',
                  deltaContext: 'vs last term',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Attendance concerns',
                  value: '74',
                  delta: '+6',
                  deltaContext: 'below 85%',
                  deltaBg: DirectorColors.redBg,
                  deltaText: DirectorColors.redText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Average grade',
                  value: '84.2%',
                  delta: '+1.1 pts',
                  deltaContext: 'this term',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _filters.map((filter) {
              final selected = _selectedGrade == filter;
              return GestureDetector(
                onTap: () => setState(() => _selectedGrade = filter),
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
                  'All students',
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
                ...filtered.map((s) {
                  final atRisk = s.status == 'At risk';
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
                                  bgColor: atRisk
                                      ? DirectorColors.redBg
                                      : DirectorColors.greenBg,
                                  textColor: atRisk
                                      ? DirectorColors.redText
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