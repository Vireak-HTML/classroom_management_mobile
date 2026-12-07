import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorSettingsAcademicYearScreen extends StatefulWidget {
  const DirectorSettingsAcademicYearScreen({super.key});

  @override
  State<DirectorSettingsAcademicYearScreen> createState() =>
      _DirectorSettingsAcademicYearScreenState();
}

class _DirectorSettingsAcademicYearScreenState
    extends State<DirectorSettingsAcademicYearScreen> {
  String _selectedYear = '2026 to 2027';

  static const _sections = [
    'School profile',
    'Academic year',
    'Grading scale',
    'Notifications',
    'Security',
  ];

  static const _terms = [
    (
      term: 'Term 1',
      starts: 'Sep 7, 2026',
      ends: 'Dec 18, 2026',
      status: 'Active',
      isActive: true,
    ),
    (
      term: 'Term 2',
      starts: 'Jan 11, 2027',
      ends: 'Mar 26, 2027',
      status: 'Upcoming',
      isActive: false,
    ),
    (
      term: 'Term 3',
      starts: 'Apr 12, 2027',
      ends: 'Jun 25, 2027',
      status: 'Upcoming',
      isActive: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Settings',
      title: 'Settings',
      subtitle: 'School-wide preferences',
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
          'Save changes',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 1,
            child: DirectorCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 8, bottom: 12),
                    child: Text(
                      'Settings',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: DirectorColors.textDark,
                      ),
                    ),
                  ),
                  ..._sections.map((section) {
                    final selected = section == 'Academic year';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? DirectorColors.primaryBlue
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          section,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w500,
                            color: selected
                                ? Colors.white
                                : DirectorColors.textDark,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            flex: 3,
            child: Column(
              children: [
                DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Academic year',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Year',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: DirectorColors.inputBorder),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedYear,
                            isExpanded: true,
                            style: const TextStyle(
                              fontSize: 13,
                              color: DirectorColors.textDark,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: '2026 to 2027',
                                child: Text('2026 to 2027'),
                              ),
                              DropdownMenuItem(
                                value: '2025 to 2026',
                                child: Text('2025 to 2026'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _selectedYear = v);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                DirectorCard(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Terms',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: DirectorColors.textDark,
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
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Add term',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              'TERM',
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
                              'STARTS',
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
                              'ENDS',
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
                      ..._terms.map((t) {
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      t.term,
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
                                      t.starts,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: DirectorColors.textDark,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      t.ends,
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
                                        bgColor: t.isActive
                                            ? DirectorColors.greenBg
                                            : DirectorColors.chipBlueBg,
                                        textColor: t.isActive
                                            ? DirectorColors.greenText
                                            : DirectorColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(
                              height: 8,
                              color: DirectorColors.divider,
                            ),
                          ],
                        );
                      }),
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
}