import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'add_students_teacher_screen.dart';
import 'student_detail_teacher_screen.dart';

class StudentListTeacherScreen extends StatefulWidget {
  const StudentListTeacherScreen({super.key});

  @override
  State<StudentListTeacherScreen> createState() =>
      _StudentListTeacherScreenState();
}

class _StudentListTeacherScreenState extends State<StudentListTeacherScreen> {
  bool _sortDescending = true;

  final List<_RosterStudent> _students = <_RosterStudent>[
    const _RosterStudent(
      initials: 'AA',
      name: 'Avery Anderson',
      subtitle: 'Student ID: 1042',
      studentId: '1042',
      score: 96.4,
      letter: 'A+',
      badgeBg: AppColors.successContainer,
      badgeFg: AppColors.success,
    ),
    const _RosterStudent(
      initials: 'LV',
      name: 'Ly Vothana',
      subtitle: 'Student ID: 1209',
      studentId: '1209',
      score: 91.0,
      letter: 'A-',
      badgeBg: AppColors.successContainer,
      badgeFg: AppColors.success,
    ),
    const _RosterStudent(
      initials: 'DM',
      name: 'Daniel Miller',
      subtitle: 'Student ID: 1045',
      studentId: '1045',
      score: 91.0,
      letter: 'A-',
      badgeBg: AppColors.successContainer,
      badgeFg: AppColors.success,
    ),
    const _RosterStudent(
      initials: 'BJ',
      name: 'Benjamin Jones',
      subtitle: 'Student ID: 1043',
      studentId: '1043',
      score: 88.1,
      letter: 'B+',
      badgeBg: AppColors.primaryContainer,
      badgeFg: AppColors.primaryDark,
    ),
    const _RosterStudent(
      initials: 'CK',
      name: 'Chloe Kim',
      subtitle: 'Missing 2 assignments',
      studentId: '1051',
      score: 74.2,
      letter: 'C',
      badgeBg: AppColors.dangerContainer,
      badgeFg: AppColors.danger,
      isWarningSubtitle: true,
    ),
  ];

  List<_RosterStudent> get _sortedStudents {
    final copy = List<_RosterStudent>.from(_students);
    copy.sort(
      (a, b) => _sortDescending
          ? b.score.compareTo(a.score)
          : a.score.compareTo(b.score),
    );
    return copy;
  }

  void _showExportNotice() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Exported Fall 2026 Final roster summary.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final roster = _sortedStudents;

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
                            title: 'Student List',
                            onBack: () => Navigator.of(context).pop(),
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _TermAverageCard(onDownload: _showExportNotice),
                                const SizedBox(height: 14),
                                const Row(
                                  children: [
                                    Expanded(
                                      child: _HighLowCard(
                                        label: 'HIGHEST',
                                        value: '99.2%',
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: _HighLowCard(
                                        label: 'LOWEST',
                                        value: '72.5%',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Student roster',
                                        style: TextStyle(
                                          color: AppColors.onSurface,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () => setState(
                                        () => _sortDescending =
                                            !_sortDescending,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 4,
                                        ),
                                        child: Row(
                                          children: [
                                            const Text(
                                              'Sort',
                                              style: TextStyle(
                                                color: AppColors.primary,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color: AppColors.onSurfaceVariant,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: const Icon(
                                                Icons.swap_vert,
                                                color: Colors.white,
                                                size: 13,
                                              ),
                                            ),
                                          ],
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
                                        blurRadius: 20,
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: List<Widget>.generate(
                                      roster.length,
                                      (index) {
                                        final student = roster[index];
                                        return Column(
                                          children: [
                                            _RosterRow(
                                              student: student,
                                              onTap: () {
                                                Navigator.of(context).push(
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        StudentDetailTeacherScreen(
                                                      initials:
                                                          student.initials,
                                                      name: student.name,
                                                      studentId:
                                                          student.studentId,
                                                      grade:
                                                          '${student.score.toStringAsFixed(1)}%',
                                                      letter: student.letter,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                            if (index < roster.length - 1)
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
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const AddStudentsTeacherScreen(),
                              ),
                            );
                          },
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 56,
                            height: 56,
                            child: Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 30,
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

class _RosterStudent {
  const _RosterStudent({
    required this.initials,
    required this.name,
    required this.subtitle,
    required this.studentId,
    required this.score,
    required this.letter,
    required this.badgeBg,
    required this.badgeFg,
    this.isWarningSubtitle = false,
  });

  final String initials;
  final String name;
  final String subtitle;
  final String studentId;
  final double score;
  final String letter;
  final Color badgeBg;
  final Color badgeFg;
  final bool isWarningSubtitle;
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

class _TermAverageCard extends StatelessWidget {
  const _TermAverageCard({required this.onDownload});

  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[AppColors.primary, AppColors.primaryDark],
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CURRENT TERM',
                      style: TextStyle(
                        color: Color(0xCCFFFFFF),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Fall 2026 Final',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onDownload,
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.arrow_downward_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '87.4',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 44,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  letterSpacing: -1,
                ),
              ),
              SizedBox(width: 10),
              Text(
                '% class avg',
                style: TextStyle(
                  color: Color(0xE6FFFFFF),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 36,
            width: double.infinity,
            child: CustomPaint(painter: _TrendLinePainter()),
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SEP',
                style: TextStyle(
                  color: Color(0xCCFFFFFF),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'OCT',
                style: TextStyle(
                  color: Color(0xCCFFFFFF),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'NOV',
                style: TextStyle(
                  color: Color(0xCCFFFFFF),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'DEC',
                style: TextStyle(
                  color: Color(0xCCFFFFFF),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(0, size.height * 0.9)
      ..lineTo(size.width * 0.34, size.height * 0.65)
      ..lineTo(size.width * 0.56, size.height * 0.45)
      ..lineTo(size.width * 0.72, size.height * 0.25)
      ..lineTo(size.width, size.height * 0.08);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HighLowCard extends StatelessWidget {
  const _HighLowCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _RosterRow extends StatelessWidget {
  const _RosterRow({required this.student, required this.onTap});

  final _RosterStudent student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                student.initials,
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
                    student.name,
                    style: const TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    student.subtitle,
                    style: TextStyle(
                      color: student.isWarningSubtitle
                          ? AppColors.danger
                          : AppColors.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: student.isWarningSubtitle
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${student.score.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: student.badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    student.letter,
                    style: TextStyle(
                      color: student.badgeFg,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
