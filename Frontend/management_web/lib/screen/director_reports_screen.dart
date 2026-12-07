import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorReportsScreen extends StatefulWidget {
  const DirectorReportsScreen({super.key});

  @override
  State<DirectorReportsScreen> createState() => _DirectorReportsScreenState();
}

class _DirectorReportsScreenState extends State<DirectorReportsScreen> {
  String _selectedTerm = 'Fall 2026';
  String _selectedBranch = 'All branches';

  static const _reportCards = [
    (
      title: 'Attendance summary',
      desc: 'Daily and weekly attendance with trends.',
    ),
    (
      title: 'Grade report',
      desc: 'Averages and distribution by subject and class.',
    ),
    (
      title: 'Enrollment',
      desc: 'New, active and withdrawn students.',
    ),
    (
      title: 'Finance summary',
      desc: 'Fees collected, outstanding and expenses.',
    ),
    (
      title: 'Staff report',
      desc: 'Teachers, workload and leave.',
    ),
    (
      title: 'Branch comparison',
      desc: 'Side-by-side branch performance.',
    ),
  ];

  static const _recentReports = [
    (
      name: 'Attendance summary',
      scope: 'All branches',
      by: 'Branch Manager',
      date: 'Nov 9',
    ),
    (
      name: 'Grade report, Fall 2026',
      scope: 'All branches',
      by: 'Director',
      date: 'Nov 6',
    ),
    (
      name: 'Enrollment by grade',
      scope: 'All branches',
      by: 'Director',
      date: 'Nov 2',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Reports',
      title: 'Reports',
      subtitle: 'Create and download reports for any branch',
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
          'Schedule report',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildDropdown(
                value: _selectedTerm,
                items: const ['Fall 2026', 'Spring 2026', 'Full Year 2026'],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedTerm = v);
                },
              ),
              const SizedBox(width: 12),
              _buildDropdown(
                value: _selectedBranch,
                items: const [
                  'All branches',
                  'Phnom Penh Central',
                  'Siem Reap',
                  'Battambang',
                  'Sihanoukville',
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedBranch = v);
                },
              ),
            ],
          ),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _reportCards.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) {
              final card = _reportCards[index];
              return DirectorCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: DirectorColors.chipBlueBg,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.bar_chart_rounded,
                        color: DirectorColors.primaryBlue,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      card.title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: DirectorColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        card.desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DirectorColors.chipBlueBg,
                        foregroundColor: DirectorColors.primaryBlue,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Generate',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recent reports',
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
                        'REPORT',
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
                        'SCOPE',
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
                        'GENERATED BY',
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
                        'DATE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                    ),
                    SizedBox(width: 80),
                  ],
                ),
                const Divider(height: 18, color: DirectorColors.divider),
                ..._recentReports.map((r) {
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                r.name,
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
                                r.scope,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.by,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.date,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 80,
                              child: TextButton(
                                onPressed: () {},
                                child: const Text(
                                  'Download',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: DirectorColors.primaryBlue,
                                  ),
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

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: DirectorColors.inputBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          style: const TextStyle(
            fontSize: 13,
            color: DirectorColors.textDark,
          ),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}