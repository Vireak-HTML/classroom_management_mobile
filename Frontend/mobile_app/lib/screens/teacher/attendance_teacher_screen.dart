import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'attendance_submitted_teacher_screen.dart';

enum _AttendanceStatus { present, late, absent }

class AttendanceTeacherScreen extends StatefulWidget {
  const AttendanceTeacherScreen({
    super.key,
    this.className = 'AP Biology',
    this.dateLabel = 'Aug 20, 2026',
  });

  final String className;
  final String dateLabel;

  @override
  State<AttendanceTeacherScreen> createState() =>
      _AttendanceTeacherScreenState();
}

class _AttendanceTeacherScreenState extends State<AttendanceTeacherScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  final List<_AttendanceStudent> _students = <_AttendanceStudent>[
    _AttendanceStudent(
      initials: 'JO',
      name: 'John',
      id: '89456',
      status: _AttendanceStatus.present,
    ),
    _AttendanceStudent(
      initials: 'JC',
      name: 'Jocheab',
      id: '09389',
      status: _AttendanceStatus.present,
    ),
    _AttendanceStudent(
      initials: 'HA',
      name: 'Hamber',
      id: '90187',
      status: _AttendanceStatus.absent,
    ),
    _AttendanceStudent(
      initials: 'LI',
      name: 'Linden',
      id: '90178',
      status: _AttendanceStatus.late,
    ),
    _AttendanceStudent(
      initials: 'YE',
      name: 'Yeji',
      id: '10209',
      status: _AttendanceStatus.absent,
    ),
  ];

  // Baseline totals matching the UI summary cards while updating interactively.
  final int _extraPresent = 28;
  final int _extraLate = 14;
  final int _extraAbsent = 3;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _presentCount =>
      _extraPresent +
      _students.where((s) => s.status == _AttendanceStatus.present).length;

  int get _lateCount =>
      _extraLate +
      _students.where((s) => s.status == _AttendanceStatus.late).length;

  int get _absentCount =>
      _extraAbsent +
      _students.where((s) => s.status == _AttendanceStatus.absent).length;

  List<_AttendanceStudent> get _filteredStudents {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _students;
    return _students
        .where(
          (s) =>
              s.name.toLowerCase().contains(q) ||
              s.id.toLowerCase().contains(q),
        )
        .toList();
  }

  void _cycleStatus(_AttendanceStudent student) {
    setState(() {
      student.status = switch (student.status) {
        _AttendanceStatus.present => _AttendanceStatus.late,
        _AttendanceStatus.late => _AttendanceStatus.absent,
        _AttendanceStatus.absent => _AttendanceStatus.present,
      };
    });
  }

  Future<void> _submitAttendance() async {
    final backToClass = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AttendanceSubmittedTeacherScreen(
          className: widget.className,
          dateLabel: widget.dateLabel,
          presentCount: _presentCount,
          lateCount: _lateCount,
          absentCount: _absentCount,
        ),
      ),
    );
    if (backToClass == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filteredStudents;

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
                        title: 'Attendance',
                        onBack: () => Navigator.of(context).pop(),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    "Today's attendance",
                                    style: TextStyle(
                                      color: AppColors.onSurface,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryContainer,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    widget.dateLabel,
                                    style: const TextStyle(
                                      color: AppColors.primaryDark,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _StatusCountCard(
                                    count: '$_presentCount',
                                    label: 'Present',
                                    background: AppColors.successContainer,
                                    foreground: AppColors.success,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _StatusCountCard(
                                    count: '$_lateCount',
                                    label: 'Late',
                                    background: AppColors.warningContainer,
                                    foreground: AppColors.onWarning,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _StatusCountCard(
                                    count: '$_absentCount',
                                    label: 'Absent',
                                    background: AppColors.dangerContainer,
                                    foreground: AppColors.danger,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _searchController,
                              onChanged: (value) =>
                                  setState(() => _query = value),
                              decoration: InputDecoration(
                                hintText: 'Find student...',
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
                              child: visible.isEmpty
                                  ? const Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text(
                                        'No matching students found.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: AppColors.onSurfaceVariant,
                                          fontSize: 14,
                                        ),
                                      ),
                                    )
                                  : Column(
                                      children: List<Widget>.generate(
                                        visible.length,
                                        (index) {
                                          final student = visible[index];
                                          return Column(
                                            children: [
                                              _StudentAttendanceRow(
                                                student: student,
                                                onToggleStatus: () =>
                                                    _cycleStatus(student),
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
                          onPressed: _submitAttendance,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text('Submit attendance'),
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

class _AttendanceStudent {
  _AttendanceStudent({
    required this.initials,
    required this.name,
    required this.id,
    required this.status,
  });

  final String initials;
  final String name;
  final String id;
  _AttendanceStatus status;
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

class _StatusCountCard extends StatelessWidget {
  const _StatusCountCard({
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

class _StudentAttendanceRow extends StatelessWidget {
  const _StudentAttendanceRow({
    required this.student,
    required this.onToggleStatus,
  });

  final _AttendanceStudent student;
  final VoidCallback onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (student.status) {
      _AttendanceStatus.present => (
        'Present',
        AppColors.successContainer,
        AppColors.success,
      ),
      _AttendanceStatus.late => (
        'Late',
        AppColors.warningContainer,
        AppColors.onWarning,
      ),
      _AttendanceStatus.absent => (
        'Absent',
        AppColors.dangerContainer,
        AppColors.danger,
      ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                  'ID: ${student.id}',
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              onTap: onToggleStatus,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
