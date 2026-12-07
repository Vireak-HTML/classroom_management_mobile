import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorStudentDetailScreen extends StatelessWidget {
  const DirectorStudentDetailScreen({super.key});

  static const _subjects = [
    (name: 'Mathematics', score: 0.98, label: '98%'),
    (name: 'Science', score: 0.96, label: '96%'),
    (name: 'History', score: 0.94, label: '94%'),
    (name: 'English', score: 0.97, label: '97%'),
    (name: 'Languages', score: 0.95, label: '95%'),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Students',
      title: 'Avery Anderson',
      subtitle: 'Grade 11 · Phnom Penh Central · ID 1042',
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
          'Edit student',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: DirectorKpiCard(
                  label: 'Average grade',
                  value: '96.4%',
                  delta: '+2.1 pts',
                  deltaContext: 'A+',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: DirectorKpiCard(
                  label: 'Attendance',
                  value: '95%',
                  delta: '-1 pt',
                  deltaContext: 'this term',
                  deltaBg: DirectorColors.redBg,
                  deltaText: DirectorColors.redText,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DirectorCard(
                  padding: const EdgeInsets.all(18),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Missing work',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '0',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      SizedBox(height: 28),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: DirectorKpiCard(
                  label: 'Absences',
                  value: '3',
                  delta: '+1',
                  deltaContext: 'this term',
                  deltaBg: DirectorColors.redBg,
                  deltaText: DirectorColors.redText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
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
                        'Grades by subject',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ..._subjects.map((s) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 110,
                                child: Text(
                                  s.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: DirectorProgressBar(progress: s.score),
                              ),
                              const SizedBox(width: 24),
                              SizedBox(
                                width: 38,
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
              const SizedBox(width: 18),
              Expanded(
                flex: 1,
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Guardians',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildGuardianRow(
                        'G1',
                        '[Guardian name]',
                        '[Phone number]',
                      ),
                      const SizedBox(height: 14),
                      _buildGuardianRow(
                        'G2',
                        '[Second guardian]',
                        '[Phone number]',
                      ),
                      const SizedBox(height: 18),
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
                            'Message guardian',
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
        ],
      ),
    );
  }

  Widget _buildGuardianRow(String initials, String name, String phone) {
    return Row(
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: DirectorColors.chipBlueBg,
          child: Text(
            initials,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: DirectorColors.primaryBlue,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: DirectorColors.textDark,
              ),
            ),
            Text(
              phone,
              style: const TextStyle(
                fontSize: 11.5,
                color: DirectorColors.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}