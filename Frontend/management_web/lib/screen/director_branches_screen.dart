import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorBranchesScreen extends StatefulWidget {
  const DirectorBranchesScreen({super.key});

  @override
  State<DirectorBranchesScreen> createState() => _DirectorBranchesScreenState();
}

class _DirectorBranchesScreenState extends State<DirectorBranchesScreen> {
  String _selectedFilter = 'All 4';

  static const _filters = [
    'All 4',
    'On track 2',
    'Watch 1',
    'Needs attention 1',
  ];

  static const _branches = [
    (
      name: 'Phnom Penh Central',
      city: 'Phnom Penh',
      initials: 'PC',
      manager: 'Branch Manager A',
      students: 820,
      teachers: 36,
      attendance: 0.96,
      attLabel: '96%',
      avgGrade: 0.851,
      avgLabel: '85.1%',
      status: 'On track',
    ),
    (
      name: 'Siem Reap',
      city: 'Siem Reap',
      initials: 'SR',
      manager: 'Branch Manager B',
      students: 640,
      teachers: 30,
      attendance: 0.88,
      attLabel: '88%',
      avgGrade: 0.834,
      avgLabel: '83.4%',
      status: 'Needs attention',
    ),
    (
      name: 'Battambang',
      city: 'Battambang',
      initials: 'BB',
      manager: 'Branch Manager C',
      students: 560,
      teachers: 27,
      attendance: 0.94,
      attLabel: '94%',
      avgGrade: 0.829,
      avgLabel: '82.9%',
      status: 'Watch',
    ),
    (
      name: 'Sihanoukville',
      city: 'Sihanoukville',
      initials: 'SV',
      manager: 'Branch Manager D',
      students: 460,
      teachers: 25,
      attendance: 0.95,
      attLabel: '95%',
      avgGrade: 0.856,
      avgLabel: '85.6%',
      status: 'On track',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _branches.where((b) {
      if (_selectedFilter.startsWith('On track')) return b.status == 'On track';
      if (_selectedFilter.startsWith('Watch')) return b.status == 'Watch';
      if (_selectedFilter.startsWith('Needs')) {
        return b.status == 'Needs attention';
      }
      return true;
    }).toList();

    return DirectorShell(
      activeNav: 'Branches',
      title: 'Branches',
      subtitle: '4 branches · 2,480 students',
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
          '+ Add branch',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: _filters.map((filter) {
              final selected = _selectedFilter == filter;
              return GestureDetector(
                onTap: () => setState(() => _selectedFilter = filter),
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
                  'All branches',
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
                        'BRANCH',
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
                        'MANAGER',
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
                        'STUDENTS',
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
                        'TEACHERS',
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
                ...filtered.map((b) {
                  final isDanger = b.status == 'Needs attention';
                  final isWarn = b.status == 'Watch';
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    b.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: DirectorColors.textDark,
                                    ),
                                  ),
                                  Text(
                                    b.city,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: DirectorColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor: DirectorColors.chipBlueBg,
                                    child: Text(
                                      b.initials,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: DirectorColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      b.manager,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: DirectorColors.textDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${b.students}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${b.teachers}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: DirectorProgressBar(
                                      progress: b.attendance,
                                      color: isDanger
                                          ? DirectorColors.redText
                                          : DirectorColors.primaryBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    b.attLabel,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: DirectorColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                b.avgLabel,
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
                                  text: b.status,
                                  bgColor: isDanger
                                      ? DirectorColors.redBg
                                      : (isWarn
                                          ? DirectorColors.amberBg
                                          : DirectorColors.greenBg),
                                  textColor: isDanger
                                      ? DirectorColors.redText
                                      : (isWarn
                                          ? DirectorColors.amberText
                                          : DirectorColors.greenText),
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
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Enrollment by branch',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ..._branches.map((b) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 140,
                                child: Text(
                                  b.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: DirectorProgressBar(
                                  progress: b.students / 900,
                                  color: DirectorColors.primaryBlue,
                                ),
                              ),
                              const SizedBox(width: 14),
                              SizedBox(
                                width: 38,
                                child: Text(
                                  '${b.students}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Average grade by branch',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ..._branches.map((b) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 140,
                                child: Text(
                                  b.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: DirectorProgressBar(
                                  progress: b.avgGrade,
                                  color: DirectorColors.greenText,
                                ),
                              ),
                              const SizedBox(width: 14),
                              SizedBox(
                                width: 46,
                                child: Text(
                                  b.avgLabel,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}