import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class AttendanceSubmittedTeacherScreen extends StatelessWidget {
  const AttendanceSubmittedTeacherScreen({
    super.key,
    this.className = 'AP Biology',
    this.dateLabel = 'Aug 20, 2026',
    this.presentCount = 30,
    this.lateCount = 15,
    this.absentCount = 5,
  });

  final String className;
  final String dateLabel;
  final int presentCount;
  final int lateCount;
  final int absentCount;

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
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: Column(
                    children: [
                      const Spacer(),
                      Container(
                        width: 84,
                        height: 84,
                        decoration: const BoxDecoration(
                          color: AppColors.successContainer,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: AppColors.success,
                          size: 44,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Attendance submitted',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.45,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$className · $dateLabel',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _SummaryBox(
                              count: '$presentCount',
                              label: 'Present',
                              background: AppColors.successContainer,
                              foreground: AppColors.success,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _SummaryBox(
                              count: '$lateCount',
                              label: 'Late',
                              background: AppColors.warningContainer,
                              foreground: AppColors.onWarning,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _SummaryBox(
                              count: '$absentCount',
                              label: 'Absent',
                              background: AppColors.dangerContainer,
                              foreground: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 50,
                              child: FilledButton(
                                onPressed: () => Navigator.of(context).pop(),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primaryContainer,
                                  foregroundColor: AppColors.primaryDark,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                child: const Text('Edit attendance'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 50,
                              child: FilledButton(
                                onPressed: () {
                                  Navigator.of(context).pop(true);
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                child: const Text('Back to class'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.count,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String count;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            count,
            style: TextStyle(
              color: foreground,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
