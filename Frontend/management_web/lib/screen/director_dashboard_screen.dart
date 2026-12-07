import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorDashboardScreen extends StatelessWidget {
  const DirectorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Dashboard',
      title: 'Dashboard',
      subtitle: 'School overview · Tue, Nov 10, 2026',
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
          'Export report',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(
                child: DirectorKpiCard(
                  label: 'Students',
                  value: '2,480',
                  delta: '+3.2%',
                  deltaContext: 'vs last term',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Teachers',
                  value: '118',
                  delta: '+4',
                  deltaContext: 'vs last term',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Attendance today',
                  value: '94.4%',
                  delta: '-0.6 pts',
                  deltaContext: 'vs target 95%',
                  deltaBg: DirectorColors.redBg,
                  deltaText: DirectorColors.redText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Average grade',
                  value: '84.2%',
                  delta: '+1.1 pts',
                  deltaContext: 'this term',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: _buildAttendanceTrendCard(),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: _buildPendingApprovalsCard(),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: _buildBranchPerformanceCard(),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: _buildNeedsAttentionCard(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceTrendCard() {
    return DirectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Attendance trend, all branches',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: DirectorColors.textDark,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: DirectorColors.chipBlueBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Last 6 weeks',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: DirectorColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 185,
            width: double.infinity,
            child: CustomPaint(
              painter: _AttendanceTrendPainter(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingApprovalsCard() {
    return DirectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pending approvals',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: DirectorColors.textDark,
                ),
              ),
              DirectorPill(
                text: '4 pending',
                bgColor: DirectorColors.redBg,
                textColor: DirectorColors.redText,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New teacher: Physics',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: DirectorColors.textDark,
                      ),
                    ),
                    Text(
                      'Phnom Penh Central · 2 h ago',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: DirectorColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const DirectorPill(
                text: 'Hire',
                bgColor: DirectorColors.chipBlueBg,
                textColor: DirectorColors.primaryBlue,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: DirectorColors.primaryBlue,
                  foregroundColor: Colors.white,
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
                  'Review',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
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
                  'Reject',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: DirectorColors.divider),
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Open class: Grade 9 Chemistry',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: DirectorColors.textDark,
                      ),
                    ),
                    Text(
                      'Siem Reap · 5 h ago',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: DirectorColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              DirectorPill(
                text: 'Class',
                bgColor: DirectorColors.chipBlueBg,
                textColor: DirectorColors.primaryBlue,
              ),
            ],
          ),
          const Divider(height: 22, color: DirectorColors.divider),
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teacher leave, Nov 12 to 14',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: DirectorColors.textDark,
                      ),
                    ),
                    Text(
                      'Phnom Penh Central · Yesterday',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: DirectorColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              DirectorPill(
                text: 'Leave',
                bgColor: DirectorColors.amberBg,
                textColor: DirectorColors.amberText,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBranchPerformanceCard() {
    const rows = [
      (
        branch: 'Phnom Penh Central',
        students: '820',
        attendance: 0.96,
        attLabel: '96%',
        avg: '85.1%',
        status: 'On track',
        isWarning: false,
        isDanger: false,
      ),
      (
        branch: 'Siem Reap',
        students: '640',
        attendance: 0.88,
        attLabel: '88%',
        avg: '83.4%',
        status: 'Needs attention',
        isWarning: false,
        isDanger: true,
      ),
      (
        branch: 'Battambang',
        students: '560',
        attendance: 0.94,
        attLabel: '94%',
        avg: '82.9%',
        status: 'Watch',
        isWarning: true,
        isDanger: false,
      ),
      (
        branch: 'Sihanoukville',
        students: '460',
        attendance: 0.95,
        attLabel: '95%',
        avg: '85.6%',
        status: 'On track',
        isWarning: false,
        isDanger: false,
      ),
    ];

    return DirectorCard(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Branch performance',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: DirectorColors.textDark,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text(
                  'View all branches',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: DirectorColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  'BRANCH',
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
          ...rows.map((r) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          r.branch,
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
                          r.students,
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
                            Expanded(
                              child: DirectorProgressBar(
                                progress: r.attendance,
                                color: r.isDanger
                                    ? DirectorColors.redText
                                    : DirectorColors.primaryBlue,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              r.attLabel,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: DirectorColors.textDark,
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          r.avg,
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
                            text: r.status,
                            bgColor: r.isDanger
                                ? DirectorColors.redBg
                                : (r.isWarning
                                    ? DirectorColors.amberBg
                                    : DirectorColors.greenBg),
                            textColor: r.isDanger
                                ? DirectorColors.redText
                                : (r.isWarning
                                    ? DirectorColors.amberText
                                    : DirectorColors.greenText),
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
    );
  }

  Widget _buildNeedsAttentionCard() {
    const alerts = [
      (
        title: 'Siem Reap attendance at 88%',
        subtitle: 'Below the 92% minimum for 3 days',
        level: 'High',
        isHigh: true,
      ),
      (
        title: 'Battambang grade average down 2.1 pts',
        subtitle: 'Compared with last month',
        level: 'Medium',
        isHigh: false,
      ),
      (
        title: '2 classes without a teacher',
        subtitle: 'Sihanoukville, from Nov 12',
        level: 'Medium',
        isHigh: false,
      ),
    ];

    return DirectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Needs attention',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: DirectorColors.textDark,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(alerts.length, (i) {
            final a = alerts[i];
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: DirectorColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.subtitle,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: DirectorColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    DirectorPill(
                      text: a.level,
                      bgColor: a.isHigh
                          ? DirectorColors.redBg
                          : DirectorColors.amberBg,
                      textColor: a.isHigh
                          ? DirectorColors.redText
                          : DirectorColors.amberText,
                    ),
                  ],
                ),
                if (i < alerts.length - 1)
                  const Divider(height: 22, color: DirectorColors.divider),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _AttendanceTrendPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double leftPad = 36;
    const double bottomPad = 24;
    final double chartW = size.width - leftPad - 12;
    final double chartH = size.height - bottomPad - 10;

    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;

    final labels = ['98%', '96%', '94%', '92%', '90%'];
    for (int i = 0; i < labels.length; i++) {
      final y = 10 + (chartH / 4) * i;
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + chartW, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(fontSize: 10.5, color: DirectorColors.textMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - 6));
    }

    // Target 95% dashed line
    final targetY = 10 + chartH * (3 / 8);
    final dashPaint = Paint()
      ..color = const Color(0xFFB45309)
      ..strokeWidth = 1.4;
    for (double x = leftPad; x < leftPad + chartW; x += 8) {
      canvas.drawLine(Offset(x, targetY), Offset(x + 4, targetY), dashPaint);
    }

    final targetTp = TextPainter(
      text: const TextSpan(
        text: 'Target 95%',
        style: TextStyle(fontSize: 10.5, color: Color(0xFFB45309)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    targetTp.paint(canvas, Offset(leftPad + chartW - targetTp.width, targetY - 14));

    const values = [93.1, 93.8, 93.0, 94.1, 94.3, 94.5];
    const weeks = ['W1', 'W2', 'W3', 'W4', 'W5', 'W6'];
    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = leftPad + (chartW / (values.length - 1)) * i * 0.92 + 12;
      final normalized = (98.0 - values[i]) / 8.0;
      final y = 10 + chartH * normalized;
      points.add(Offset(x, y));

      final wTp = TextPainter(
        text: TextSpan(
          text: weeks[i],
          style: const TextStyle(fontSize: 10.5, color: DirectorColors.textMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      wTp.paint(canvas, Offset(x - wTp.width / 2, size.height - 16));
    }

    final linePaint = Paint()
      ..color = DirectorColors.primaryBlue
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = DirectorColors.primaryBlue;
    for (final pt in points) {
      canvas.drawCircle(pt, 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}