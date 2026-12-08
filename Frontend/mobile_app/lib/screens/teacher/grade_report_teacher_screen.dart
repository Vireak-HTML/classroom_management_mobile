import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import '../dialog/export_grades_sheet.dart';

import '../../theme/app_colors.dart';
import 'student_detail_teacher_screen.dart';

class GradeReportTeacherScreen extends StatefulWidget {
  const GradeReportTeacherScreen({super.key});

  @override
  State<GradeReportTeacherScreen> createState() =>
      _GradeReportTeacherScreenState();
}

class _GradeReportTeacherScreenState extends State<GradeReportTeacherScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';
  String _query = '';

  static const List<_GradeReportEntry> _entries = <_GradeReportEntry>[
    _GradeReportEntry(
      initials: 'KS',
      name: 'Kev Soknang',
      studentId: '1011',
      gradePercent: 88,
      attendancePercent: 95,
      letter: 'B+',
      dotColor: AppColors.success,
      isPresent: true,
    ),
    _GradeReportEntry(
      initials: 'LV',
      name: 'Ly Vothana',
      studentId: '1209',
      gradePercent: 88,
      attendancePercent: 95,
      letter: 'B+',
      dotColor: AppColors.success,
      isPresent: true,
    ),
    _GradeReportEntry(
      initials: 'SL',
      name: 'Say Linden',
      studentId: '1018',
      gradePercent: 88,
      attendancePercent: 95,
      letter: 'B+',
      dotColor: AppColors.success,
      isPresent: true,
    ),
    _GradeReportEntry(
      initials: 'SW',
      name: 'Sophia Williams',
      studentId: '1024',
      gradePercent: 94,
      attendancePercent: 100,
      letter: 'A',
      dotColor: AppColors.success,
      isPresent: true,
    ),
    _GradeReportEntry(
      initials: 'MC',
      name: 'Marcus Chen',
      studentId: '1031',
      gradePercent: 98,
      attendancePercent: 96,
      letter: 'A+',
      dotColor: AppColors.success,
      isPresent: true,
    ),
    _GradeReportEntry(
      initials: 'SR',
      name: 'Sophia Rodriguez',
      studentId: '1037',
      gradePercent: 89,
      attendancePercent: 92,
      letter: 'B+',
      dotColor: AppColors.amber,
      isPresent: false,
    ),
    _GradeReportEntry(
      initials: 'AJ',
      name: 'Ava Johnson',
      studentId: '1049',
      gradePercent: 78,
      attendancePercent: 84,
      letter: 'C+',
      dotColor: AppColors.danger,
      isPresent: false,
      lowStats: true,
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_GradeReportEntry> get _filteredEntries {
    final q = _query.trim().toLowerCase();
    return _entries.where((entry) {
      final matchesFilter = switch (_selectedFilter) {
        'Present' => entry.isPresent,
        'Absent' => !entry.isPresent,
        _ => true,
      };
      final matchesQuery = q.isEmpty || entry.name.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  void _downloadReport() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Grade Report downloaded.'),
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
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                          child: _TopBar(
                            title: 'Grade Report',
                            onBack: () => Navigator.of(context).pop(),
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _searchController,
                                  onChanged: (value) =>
                                      setState(() => _query = value),
                                  decoration: InputDecoration(
                                    hintText: 'Search students...',
                                    hintStyle: const TextStyle(
                                      color: AppColors.onSurfaceVariant,
                                      fontSize: 14,
                                    ),
                                    filled: true,
                                    fillColor: AppColors.card,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 14,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFD0D6E2),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFD0D6E2),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      borderSide: const BorderSide(
                                        color: AppColors.primary,
                                        width: 1.4,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _FilterChipPill(
                                        label: 'All students 32',
                                        selected: _selectedFilter == 'All',
                                        onTap: () => setState(
                                          () => _selectedFilter = 'All',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _FilterChipPill(
                                        label: 'Present 30',
                                        selected: _selectedFilter == 'Present',
                                        onTap: () => setState(
                                          () => _selectedFilter = 'Present',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _FilterChipPill(
                                        label: 'Absent 2',
                                        selected: _selectedFilter == 'Absent',
                                        onTap: () => setState(
                                          () => _selectedFilter = 'Absent',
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
                                            _GradeReportRow(
                                              entry: entry,
                                              onTap: () {
                                                Navigator.of(context).push(
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        StudentDetailTeacherScreen(
                                                      initials: entry.initials,
                                                      name: entry.name,
                                                      studentId:
                                                          entry.studentId,
                                                      grade:
                                                          '${entry.gradePercent}%',
                                                      letter: entry.letter,
                                                      attendance:
                                                          '${entry.attendancePercent}%',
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
                      ],
                    ),
                    Positioned(
                      right: 20,
                      bottom: 24,
                      child: Material(
                        color: AppColors.primary,
                        elevation: 8,
                        shadowColor: const Color(0x4D0050CB),
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: () => showExportGradesSheet(context),
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 56,
                            height: 56,
                            child: Icon(
                              Icons.arrow_downward_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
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

class _GradeReportEntry {
  const _GradeReportEntry({
    required this.initials,
    required this.name,
    required this.studentId,
    required this.gradePercent,
    required this.attendancePercent,
    required this.letter,
    required this.dotColor,
    required this.isPresent,
    this.lowStats = false,
  });

  final String initials;
  final String name;
  final String studentId;
  final int gradePercent;
  final int attendancePercent;
  final String letter;
  final Color dotColor;
  final bool isPresent;
  final bool lowStats;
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

class _GradeReportRow extends StatelessWidget {
  const _GradeReportRow({required this.entry, required this.onTap});

  final _GradeReportEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gradeColor = entry.lowStats ? AppColors.amber : AppColors.primary;
    final attendanceColor =
        entry.lowStats ? AppColors.danger : AppColors.primary;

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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          entry.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.onSurface,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: entry.dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                      children: [
                        const TextSpan(text: 'Grade '),
                        TextSpan(
                          text: '${entry.gradePercent}%',
                          style: TextStyle(
                            color: gradeColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const TextSpan(text: ' · Attendance '),
                        TextSpan(
                          text: '${entry.attendancePercent}%',
                          style: TextStyle(
                            color: attendanceColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.onSurfaceVariant,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
