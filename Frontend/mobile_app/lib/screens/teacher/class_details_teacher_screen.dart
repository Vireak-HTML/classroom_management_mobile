import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'assignments_empty_teacher_screen.dart';
import 'assignments_teacher_screen.dart';
import 'attendance_teacher_screen.dart';
import 'class_settings_teacher_screen.dart';
import 'grade_report_teacher_screen.dart';
import 'student_list_teacher_screen.dart';
import 'submissions_teacher_screen.dart';

class ClassDetailsTeacherScreen extends StatelessWidget {
  const ClassDetailsTeacherScreen({
    super.key,
    this.className = 'AP Biology',
    this.periodLabel = 'Period 3',
    this.trackLabel = 'Honors',
    this.roomAndTeacher = 'Room 305 · Ms. Frizzle',
    this.hasAssignments = true,
  });

  final String className;
  final String periodLabel;
  final String trackLabel;
  final String roomAndTeacher;
  final bool hasAssignments;

  @override
  Widget build(BuildContext context) {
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
                      child: Row(
                        children: [
                          _CircleIconButton(
                            icon: Icons.chevron_left,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const Expanded(
                            child: Text(
                              'Class Details',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.35,
                              ),
                            ),
                          ),
                          _CircleIconButton(
                            icon: Icons.settings_outlined,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ClassSettingsTeacherScreen(
                                    className: className,
                                    subtitle: '$roomAndTeacher · $periodLabel',
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: <Color>[
                                    AppColors.primary,
                                    AppColors.primaryDark,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x330050CB),
                                    offset: Offset(0, 8),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          periodLabel,
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.onSurface,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          trackLabel,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    className,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    roomAndTeacher,
                                    style: const TextStyle(
                                      color: Color(0xE6FFFFFF),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            _DetailMenuCard(
                              icon: Icons.people_outline,
                              iconBg: AppColors.primaryContainer,
                              iconFg: AppColors.primary,
                              title: 'Attendance',
                              subtitle: '0/50 present today',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => AttendanceTeacherScreen(
                                      className: className,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            _DetailMenuCard(
                              icon: Icons.school_outlined,
                              iconBg: AppColors.primaryContainer,
                              iconFg: AppColors.primary,
                              title: 'Student Directory',
                              subtitle: '50 students',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const StudentListTeacherScreen(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            _DetailMenuCard(
                              icon: Icons.bar_chart_rounded,
                              iconBg: AppColors.successContainer,
                              iconFg: AppColors.success,
                              title: 'Grades',
                              subtitle: '90% class average',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const GradeReportTeacherScreen(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            _DetailMenuCard(
                              icon: Icons.assignment_outlined,
                              iconBg: AppColors.warningContainer,
                              iconFg: AppColors.onWarning,
                              title: 'Assignments',
                              subtitle: hasAssignments
                                  ? '10 due this week'
                                  : 'No assignments yet',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => hasAssignments
                                        ? const AssignmentsTeacherScreen()
                                        : AssignmentsEmptyTeacherScreen(
                                            className: className,
                                          ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Up next',
                                    style: TextStyle(
                                      color: AppColors.onSurface,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            const AssignmentsTeacherScreen(),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    'View all',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(16),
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
                                  _UpcomingItemRow(
                                    month: 'Aug',
                                    day: '16',
                                    title: 'Windows Server Admin',
                                    subtitle: 'Due tonight',
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              SubmissionsTeacherScreen(
                                            assignmentTitle:
                                                'Windows Server Admin',
                                            subtitle: '$className · Due tonight',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  const Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: AppColors.divider,
                                  ),
                                  _UpcomingItemRow(
                                    month: 'Aug',
                                    day: '18',
                                    title: 'SE and Programming',
                                    subtitle: 'Due Friday',
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              SubmissionsTeacherScreen(
                                            assignmentTitle:
                                                'SE and Programming',
                                            subtitle: '$className · Due Friday',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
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

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: const Color(0x14000000),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: AppColors.onSurface, size: 22),
        ),
      ),
    );
  }
}

class _DetailMenuCard extends StatelessWidget {
  const _DetailMenuCard({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                offset: Offset(0, 4),
                blurRadius: 16,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconFg, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingItemRow extends StatelessWidget {
  const _UpcomingItemRow({
    required this.month,
    required this.day,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String month;
  final String day;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    month,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    day,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
