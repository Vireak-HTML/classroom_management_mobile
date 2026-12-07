import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorReportPreviewScreen extends StatelessWidget {
  const DirectorReportPreviewScreen({super.key});

  static const _branchRows = [
    (
      branch: 'Phnom Penh Central',
      att: 0.96,
      attLabel: '96%',
      late: '2.4%',
      absent: '1.6%',
      low: false,
    ),
    (
      branch: 'Siem Reap',
      att: 0.88,
      attLabel: '88%',
      late: '2.4%',
      absent: '1.6%',
      low: true,
    ),
    (
      branch: 'Battambang',
      att: 0.94,
      attLabel: '94%',
      late: '2.4%',
      absent: '1.6%',
      low: false,
    ),
    (
      branch: 'Sihanoukville',
      att: 0.95,
      attLabel: '95%',
      late: '2.4%',
      absent: '1.6%',
      low: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Reports',
      title: 'Attendance summary',
      subtitle: 'Fall 2026 · All branches',
      headerAction: Row(
        children: [
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: DirectorColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Download PDF',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: DirectorColors.chipBlueBg,
              foregroundColor: DirectorColors.primaryBlue,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Download Excel',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(
                child: DirectorKpiCard(
                  label: 'Average attendance',
                  value: '94.4%',
                  delta: '-0.6 pts',
                  deltaContext: 'vs target 95%',
                  deltaBg: DirectorColors.redBg,
                  deltaText: DirectorColors.redText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorCard(
                  padding: EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Best branch',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '96%',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      SizedBox(height: 8),
                      DirectorPill(
                        text: 'Phnom Penh Central',
                        bgColor: DirectorColors.greenBg,
                        textColor: DirectorColors.greenText,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorCard(
                  padding: EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lowest branch',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '88%',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      SizedBox(height: 8),
                      DirectorPill(
                        text: 'Siem Reap',
                        bgColor: DirectorColors.redBg,
                        textColor: DirectorColors.redText,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Days below target',
                  value: '7',
                  delta: '+2',
                  deltaContext: 'this term',
                  deltaBg: DirectorColors.redBg,
                  deltaText: DirectorColors.redText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Attendance trend',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: CustomPaint(painter: _ReportTrendPainter()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'By branch',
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
                        'BRANCH',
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
                        'LATE',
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
                        'ABSENT',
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
                ..._branchRows.map((r) {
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
                              flex: 3,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: DirectorProgressBar(
                                      progress: r.att,
                                      color: r.low
                                          ? DirectorColors.redText
                                          : DirectorColors.primaryBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    r.attLabel,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: DirectorColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.late,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.absent,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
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
}

class _ReportTrendPainter extends CustomPainter {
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
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartW * 0.65, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(fontSize: 10.5, color: DirectorColors.textMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - 6));
    }

    final targetY = 10 + chartH * (3 / 8);
    final dashPaint = Paint()
      ..color = const Color(0xFFB45309)
      ..strokeWidth = 1.4;
    for (double x = leftPad; x < leftPad + chartW * 0.65; x += 8) {
      canvas.drawLine(Offset(x, targetY), Offset(x + 4, targetY), dashPaint);
    }

    final targetTp = TextPainter(
      text: const TextSpan(
        text: 'Target 95%',
        style: TextStyle(fontSize: 10.5, color: Color(0xFFB45309)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    targetTp.paint(
      canvas,
      Offset(leftPad + chartW * 0.65 - targetTp.width, targetY - 14),
    );

    const values = [93.1, 93.8, 93.0, 94.1, 94.3, 94.5];
    const weeks = ['W1', 'W2', 'W3', 'W4', 'W5', 'W6'];
    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = leftPad + (chartW * 0.6 / (values.length - 1)) * i + 10;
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