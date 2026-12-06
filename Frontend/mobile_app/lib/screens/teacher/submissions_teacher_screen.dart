import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'student_detail_teacher_screen.dart';

enum _SubmissionState { needsGrading, graded, missing }

class SubmissionsTeacherScreen extends StatefulWidget {
  const SubmissionsTeacherScreen({
    super.key,
    this.assignmentTitle = 'Photosynthesis Essay',
    this.subtitle = 'Bio 101-A · Due today',
  });

  final String assignmentTitle;
  final String subtitle;

  @override
  State<SubmissionsTeacherScreen> createState() =>
      _SubmissionsTeacherScreenState();
}

class _SubmissionsTeacherScreenState extends State<SubmissionsTeacherScreen> {
  String _selectedFilter = 'All';

  static const List<_SubmissionEntry> _entries = <_SubmissionEntry>[
    _SubmissionEntry(
      initials: 'AA',
      name: 'Avery Anderson',
      studentId: '1042',
      subtitle: 'Turned in 10:42 PM',
      badge: 'Needs grading',
      state: _SubmissionState.needsGrading,
      grade: '96.4%',
      letter: 'A+',
    ),
    _SubmissionEntry(
      initials: 'LV',
      name: 'Ly Vothana',
      studentId: '1209',
      subtitle: 'Graded',
      badge: '92%',
      state: _SubmissionState.graded,
      grade: '91.0%',
      letter: 'A-',
    ),
    _SubmissionEntry(
      initials: 'CK',
      name: 'Chloe Kim',
      studentId: '1051',
      subtitle: 'Not turned in',
      badge: 'Missing',
      state: _SubmissionState.missing,
      grade: '74.2%',
      letter: 'C',
    ),
    _SubmissionEntry(
      initials: 'DM',
      name: 'Daniel Miller',
      studentId: '1045',
      subtitle: 'Turned in yesterday',
      badge: 'Needs grading',
      state: _SubmissionState.needsGrading,
      grade: '91.0%',
      letter: 'A-',
    ),
    _SubmissionEntry(
      initials: 'BJ',
      name: 'Benjamin Jones',
      studentId: '1043',
      subtitle: 'Graded',
      badge: '88%',
      state: _SubmissionState.graded,
      grade: '88.1%',
      letter: 'B+',
    ),
  ];

  List<_SubmissionEntry> get _filteredEntries {
    return switch (_selectedFilter) {
      'To grade' => _entries
          .where((e) => e.state == _SubmissionState.needsGrading)
          .toList(),
      'Graded' =>
          _entries.where((e) => e.state == _SubmissionState.graded).toList(),
      'Missing' =>
          _entries.where((e) => e.state == _SubmissionState.missing).toList(),
      _ => _entries,
    };
  }

  void _remindMissing() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Reminder sent to 6 missing students.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filteredEntries;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final pageWidth = math.min(constraints.maxWidth, 440.0);

          return Center(
            child: SizedBox(
              width: pageWidth,
              height: constraints.maxHeight,
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                      child: _TopBar(
                        title: 'Submissions',
                        onBack: () => Navigator.of(context).pop(),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              widget.assignmentTitle,
                              style: const TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.45,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.subtitle,
                              style: const TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Row(
                              children: [
                                Expanded(
                                  child: _MetricCard(
                                    value: '18',
                                    label: 'Turned in',
                                    valueColor: AppColors.primary,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: _MetricCard(
                                    value: '6',
                                    label: 'Missing',
                                    valueColor: AppColors.danger,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: _MetricCard(
                                    value: '7',
                                    label: 'Graded',
                                    valueColor: AppColors.success,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _FilterChipPill(
                                    label: 'All 24',
                                    selected: _selectedFilter == 'All',
                                    onTap: () =>
                                        setState(() => _selectedFilter = 'All'),
                                  ),
                                  const SizedBox(width: 8),
                                  _FilterChipPill(
                                    label: 'To grade 11',
                                    selected: _selectedFilter == 'To grade',
                                    onTap: () => setState(
                                      () => _selectedFilter = 'To grade',
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _FilterChipPill(
                                    label: 'Graded 7',
                                    selected: _selectedFilter == 'Graded',
                                    onTap: () => setState(
                                      () => _selectedFilter = 'Graded',
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _FilterChipPill(
                                    label: 'Missing 6',
                                    selected: _selectedFilter == 'Missing',
                                    onTap: () => setState(
                                      () => _selectedFilter = 'Missing',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0A000000),
                                    offset: Offset(0, 4),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              child: Column(
                                children: List<Widget>.generate(
                                  visible.length,
                                  (index) {
                                    final entry = visible[index];
                                    return Column(
                                      children: [
                                        _SubmissionRow(
                                          entry: entry,
                                          onTap: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) =>
                                                    StudentDetailTeacherScreen(
                                                  initials: entry.initials,
                                                  name: entry.name,
                                                  studentId: entry.studentId,
                                                  grade: entry.grade,
                                                  letter: entry.letter,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        if (index < visible.length - 1)
                                          const Divider(
                                            height: 1,
                                            thickness: 1,
                                            color: AppColors.divider,
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: _remindMissing,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryContainer,
                            foregroundColor: AppColors.primaryDark,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text('Remind missing students (6)'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SubmissionEntry {
  const _SubmissionEntry({
    required this.initials,
    required this.name,
    required this.studentId,
    required this.subtitle,
    required this.badge,
    required this.state,
    required this.grade,
    required this.letter,
  });

  final String initials;
  final String name;
  final String studentId;
  final String subtitle;
  final String badge;
  final _SubmissionState state;
  final String grade;
  final String letter;
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: AppColors.card,
          shape: const CircleBorder(),
          elevation: 2,
          shadowColor: const Color(0x14000000),
          child: InkWell(
            onTap: onBack,
            customBorder: const CircleBorder(),
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(
                Icons.chevron_left,
                color: AppColors.onSurface,
                size: 24,
              ),
            ),
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.35,
            ),
          ),
        ),
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.primaryContainer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Text(
            'MF',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            offset: Offset(0, 4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.card,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFD0D6E2),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _SubmissionRow extends StatelessWidget {
  const _SubmissionRow({required this.entry, required this.onTap});

  final _SubmissionEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (entry.state) {
      _SubmissionState.needsGrading => (
        AppColors.primaryContainer,
        AppColors.primaryDark,
      ),
      _SubmissionState.graded => (
        AppColors.successContainer,
        AppColors.success,
      ),
      _SubmissionState.missing => (
        AppColors.dangerContainer,
        AppColors.danger,
      ),
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                entry.initials,
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    style: const TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.subtitle,
                    style: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                entry.badge,
                style: TextStyle(
                  color: fg,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
