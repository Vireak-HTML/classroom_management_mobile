import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorBranchDetailScreen extends StatefulWidget {
  const DirectorBranchDetailScreen({super.key});

  @override
  State<DirectorBranchDetailScreen> createState() =>
      _DirectorBranchDetailScreenState();
}

class _DirectorBranchDetailScreenState
    extends State<DirectorBranchDetailScreen> {
  String _selectedTab = 'Overview';

  static const _tabs = [
    'Overview',
    'Teachers',
    'Students',
    'Finance',
    'Permissions',
  ];

  static const _grades = [
    (label: 'Grade 7', pct: 97),
    (label: 'Grade 8', pct: 96),
    (label: 'Grade 9', pct: 95),
    (label: 'Grade 10', pct: 96),
    (label: 'Grade 11', pct: 94),
    (label: 'Grade 12', pct: 93),
  ];

  static const _classes = [
    (
      name: 'Advanced Mathematics',
      teacher: 'Ms. Chen',
      avg: '91%',
      att: 0.97,
      attLabel: '97%',
      low: false,
    ),
    (
      name: 'Physics 101',
      teacher: 'Mr. Davis',
      avg: '84%',
      att: 0.94,
      attLabel: '94%',
      low: false,
    ),
    (
      name: 'AP Biology',
      teacher: 'Mrs. Kanhna',
      avg: '88%',
      att: 0.95,
      attLabel: '95%',
      low: false,
    ),
    (
      name: 'World History II',
      teacher: 'Mrs. Reynolds',
      avg: '79%',
      att: 0.89,
      attLabel: '89%',
      low: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Branches',
      title: 'Phnom Penh Central',
      subtitle: 'Branches / Phnom Penh Central · Manager: Branch Manager A',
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFDCE8FD),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'You are viewing this branch as the School Director. Use View as Branch Manager to see exactly what its manager sees.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: DirectorColors.primaryBlue,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(
                child: DirectorKpiCard(
                  label: 'Students',
                  value: '820',
                  delta: '+12',
                  deltaContext: 'this month',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Teachers',
                  value: '36',
                  delta: '2 on leave',
                  deltaContext: 'today',
                  deltaBg: DirectorColors.redBg,
                  deltaText: DirectorColors.redText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Attendance today',
                  value: '96%',
                  delta: '+1 pt',
                  deltaContext: 'vs branch average',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Average grade',
                  value: '85.1%',
                  delta: '+0.8 pts',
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
            children: _tabs.map((tab) {
              final selected = _selectedTab == tab;
              return GestureDetector(
                onTap: () => setState(() => _selectedTab = tab),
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
                    tab,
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
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Attendance by grade level, today',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: _grades.map((g) {
                          final barH = (g.pct - 75) * 4.8;
                          return Column(
                            children: [
                              Text(
                                '${g.pct}%',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                width: 42,
                                height: barH,
                                decoration: BoxDecoration(
                                  color: DirectorColors.primaryBlue,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                g.label,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: DirectorColors.textMuted,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Branch manager',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: DirectorColors.chipBlueBg,
                            child: Text(
                              'BA',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: DirectorColors.primaryBlue,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Branch Manager A',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                              Text(
                                'Last active today',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: DirectorColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Can manage teachers, students and classes here. Hiring, leave and budget go to you for approval.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DirectorColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DirectorColors.chipBlueBg,
                            foregroundColor: DirectorColors.primaryBlue,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Edit permissions',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Class performance',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        'CLASS',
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
                        'AVG GRADE',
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
                  ],
                ),
                const Divider(height: 18, color: DirectorColors.divider),
                ..._classes.map((c) {
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                c.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                c.teacher,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                c.avg,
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
                                      progress: c.att,
                                      color: c.low
                                          ? DirectorColors.redText
                                          : DirectorColors.primaryBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    c.attLabel,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: DirectorColors.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 8, color: DirectorColors.divider),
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