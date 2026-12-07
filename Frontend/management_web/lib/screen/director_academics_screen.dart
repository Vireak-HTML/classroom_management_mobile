import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorAcademicsScreen extends StatelessWidget {
  const DirectorAcademicsScreen({super.key});

  static const _subjectAverages = [
    (subject: 'Mathematics', score: 0.825, label: '82.5%'),
    (subject: 'Science', score: 0.850, label: '85.0%'),
    (subject: 'History', score: 0.795, label: '79.5%'),
    (subject: 'English', score: 0.860, label: '86.0%'),
    (subject: 'Languages', score: 0.852, label: '85.2%'),
  ];

  static const _gradeDistribution = [
    (label: 'A (90 to 100)', pct: 0.31, text: '31%', color: Color(0xFF15803D)),
    (
      label: 'B (80 to 89)',
      pct: 0.38,
      text: '38%',
      color: DirectorColors.primaryBlue,
    ),
    (label: 'C (70 to 79)', pct: 0.21, text: '21%', color: Color(0xFFB45309)),
    (
      label: 'D (60 to 69)',
      pct: 0.07,
      text: '7%',
      color: DirectorColors.redText,
    ),
    (
      label: 'F (below 60)',
      pct: 0.03,
      text: '3%',
      color: DirectorColors.redText,
    ),
  ];

  static const _branchSubjectRows = [
    (subject: 'Mathematics', pp: '84%', sr: '80%', bb: '81%', sv: '85%'),
    (subject: 'Science', pp: '86%', sr: '83%', bb: '84%', sv: '87%'),
    (subject: 'History', pp: '80%', sr: '78%', bb: '79%', sv: '81%'),
    (subject: 'English', pp: '88%', sr: '84%', bb: '85%', sv: '87%'),
    (subject: 'Languages', pp: '86%', sr: '84%', bb: '85%', sv: '86%'),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Academics',
      title: 'Academics',
      subtitle: 'Performance across branches · Fall 2026',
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
          'Export',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Average grade by subject',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ..._subjectAverages.map((s) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 110,
                                child: Text(
                                  s.subject,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: DirectorProgressBar(
                                  progress: s.score,
                                  color: DirectorColors.primaryBlue,
                                ),
                              ),
                              const SizedBox(width: 14),
                              SizedBox(
                                width: 46,
                                child: Text(
                                  s.label,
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
                        'Grade distribution',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ..._gradeDistribution.map((g) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 110,
                                child: Text(
                                  g.label,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: DirectorProgressBar(
                                  progress: g.pct * 1.5,
                                  color: g.color,
                                ),
                              ),
                              const SizedBox(width: 14),
                              SizedBox(
                                width: 38,
                                child: Text(
                                  g.text,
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
          const SizedBox(height: 18),
          DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Subject average by branch',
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
                        'PHNOM PENH CENTRAL',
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
                        'SIEM REAP',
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
                        'BATTAMBANG',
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
                        'SIHANOUKVILLE',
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
                ..._branchSubjectRows.map((r) {
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                r.subject,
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
                                r.pp,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.sr,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: DirectorColors.redText,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.bb,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.sv,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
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