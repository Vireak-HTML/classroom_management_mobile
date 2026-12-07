import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorSettingsScreen extends StatefulWidget {
  const DirectorSettingsScreen({super.key});

  @override
  State<DirectorSettingsScreen> createState() => _DirectorSettingsScreenState();
}

class _DirectorSettingsScreenState extends State<DirectorSettingsScreen> {
  String _selectedSection = 'School profile';
  String _academicYear = '2026 to 2027';

  static const _sections = [
    'School profile',
    'Academic year',
    'Grading scale',
    'Notifications',
    'Security',
  ];

  static const _gradingScale = [
    (grade: 'A', range: '90 to 100', meaning: 'Excellent'),
    (grade: 'B', range: '80 to 89', meaning: 'Good'),
    (grade: 'C', range: '70 to 79', meaning: 'Satisfactory'),
    (grade: 'D', range: '60 to 69', meaning: 'Needs improvement'),
    (grade: 'F', range: 'Below 60', meaning: 'Failing'),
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
                    final selected = _selectedSection == section;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: InkWell(
                        onTap: () => setState(() => _selectedSection = section),
                        borderRadius: BorderRadius.circular(20),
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
                        'School profile',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField('School name', 'School name'),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildTextField(
                              'Contact email',
                              'contact@school.edu',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField('Phone', 'Add phone number'),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Academic year',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  height: 42,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: DirectorColors.inputBorder,
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _academicYear,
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
                                        if (v != null) {
                                          setState(() => _academicYear = v);
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildTextField('Address', 'School address'),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Grading scale',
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
                            flex: 1,
                            child: Text(
                              'GRADE',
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
                              'RANGE',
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
                              'MEANING',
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
                      ..._gradingScale.map((g) {
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 1,
                                    child: Text(
                                      g.grade,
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
                                      g.range,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: DirectorColors.textDark,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      g.meaning,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: DirectorColors.textDark,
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

  Widget _buildTextField(String label, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: DirectorColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: DirectorColors.inputBorder),
          ),
          child: TextField(
            style: const TextStyle(
              fontSize: 13.5,
              color: DirectorColors.textDark,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                fontSize: 13,
                color: DirectorColors.textMuted,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ),
      ],
    );
  }
}