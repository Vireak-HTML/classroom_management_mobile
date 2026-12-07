import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorTeacherProfileScreen extends StatelessWidget {
  const DirectorTeacherProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Staff',
      title: 'Ms. Chen',
      subtitle: 'Mathematics · Phnom Penh Central',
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
          'Message',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 1,
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Profile',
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
                        radius: 26,
                        backgroundColor: DirectorColors.chipBlueBg,
                        child: Text(
                          'MC',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: DirectorColors.primaryBlue,
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      DirectorPill(
                        text: 'Active',
                        bgColor: DirectorColors.greenBg,
                        textColor: DirectorColors.greenText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildInfoField('Email', '[ms.chen@school.edu]'),
                  _buildInfoField('Phone', '[Add phone number]'),
                  _buildInfoField('Started', '[Month Year]'),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 42,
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
                        'Edit profile',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DirectorCard(
                        padding: const EdgeInsets.all(18),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Classes',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: DirectorColors.textMuted,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              '5',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: DirectorColors.textDark,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'this term',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: DirectorColors.textMuted,
                              ),
                            ),
                          ],
                        ),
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
                              'Attendance',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: DirectorColors.textMuted,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              '98%',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: DirectorColors.textDark,
                              ),
                            ),
                            SizedBox(height: 8),
                            DirectorPill(
                              text: '+1 pt',
                              bgColor: DirectorColors.greenBg,
                              textColor: DirectorColors.greenText,
                            ),
                          ],
                        ),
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
                              'Avg class grade',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: DirectorColors.textMuted,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              '88%',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: DirectorColors.textDark,
                              ),
                            ),
                            SizedBox(height: 8),
                            DirectorPill(
                              text: '+2 pts',
                              bgColor: DirectorColors.greenBg,
                              textColor: DirectorColors.greenText,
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
                        'Classes',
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
                      _buildClassRow('Advanced Mathematics', '24', '91%', 0.97),
                      const Divider(height: 12, color: DirectorColors.divider),
                      _buildClassRow('Algebra 2', '22', '82%', 0.93),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Leave history',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      Divider(height: 22, color: DirectorColors.divider),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Teacher leave, Nov 12 to 14',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Requested by Branch Manager A',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: DirectorColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DirectorPill(
                            text: 'Pending',
                            bgColor: DirectorColors.amberBg,
                            textColor: DirectorColors.amberText,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: DirectorColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: DirectorColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassRow(
    String name,
    String students,
    String avg,
    double att,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              name,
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
              students,
              style: const TextStyle(
                fontSize: 13,
                color: DirectorColors.textDark,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              avg,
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
                Expanded(child: DirectorProgressBar(progress: att)),
                const SizedBox(width: 10),
                Text(
                  '${(att * 100).round()}%',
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
    );
  }
}