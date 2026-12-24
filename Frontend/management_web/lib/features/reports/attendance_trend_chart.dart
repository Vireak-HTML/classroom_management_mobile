import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';

/// Weekly attendance as a line, with the target as a dashed line.
class AttendanceTrendChart extends StatelessWidget {
  final List<Map<String, dynamic>> trend;
  final num target;

  const AttendanceTrendChart({super.key, required this.trend, required this.target});

  @override
  Widget build(BuildContext context) {
    final points = [
      for (final t in trend)
        if (asNum(t['attendance']) case final num value)
          (label: dateText(t['week_of']).split(',').first, value: value.toDouble()),
    ];
    if (points.isEmpty) {
      return const SizedBox(
        height: 80,
        width: double.infinity,
        child: Center(child: Text('No attendance recorded in this period.', style: AppText.muted)),
      );
    }
    return Semantics(
      image: true,
      excludeSemantics: true,
      label: 'Weekly attendance: ${points.map((p) => '${p.label} ${percentText(p.value)}').join(', ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '- - -  Target ${percentText(target)}',
            style: AppText.muted.copyWith(color: _TrendPainter.targetColor),
          ),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: CustomPaint(painter: _TrendPainter(points, target.toDouble(), DefaultTextStyle.of(context).style)),
          ),
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  static const targetColor = AppColors.warning;

  final List<({String label, double value})> points;
  final double target;
  final TextStyle baseStyle;

  _TrendPainter(this.points, this.target, this.baseStyle);

  TextPainter _text(String text, Color color) => TextPainter(
        text: TextSpan(text: text, style: baseStyle.copyWith(fontSize: 12, color: color)),
        textDirection: TextDirection.ltr,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    const left = 40.0, top = 10.0, bottom = 24.0;
    final width = size.width - left - 12;
    final height = size.height - top - bottom;

    // The scale covers every point and the target, in round steps.
    final values = [target, for (final p in points) p.value];
    const maxY = 100.0;
    final lowest = values.reduce((a, b) => a < b ? a : b);
    final gridStep = lowest > 80 ? 5.0 : (lowest > 50 ? 10.0 : 25.0);
    final minY = lowest <= 0 ? 0.0 : ((lowest - 0.1) / gridStep).floor() * gridStep;
    double yFor(double v) => top + height * (maxY - v) / (maxY - minY);

    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var v = maxY; v >= minY; v -= gridStep) {
      canvas.drawLine(Offset(left, yFor(v)), Offset(left + width, yFor(v)), grid);
      final label = _text(percentText(v), AppColors.muted);
      label.paint(canvas, Offset(left - 6 - label.width, yFor(v) - 6));
    }

    final dash = Paint()
      ..color = targetColor
      ..strokeWidth = 1.4;
    for (var x = left; x < left + width; x += 8) {
      canvas.drawLine(Offset(x, yFor(target)), Offset(x + 4, yFor(target)), dash);
    }

    final step = points.length > 1 ? (width - 40) / (points.length - 1) : 0.0;
    final offsets = [
      for (var i = 0; i < points.length; i++) Offset(left + 20 + step * i, yFor(points[i].value)),
    ];
    final line = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    canvas.drawPath(Path()..addPolygon(offsets, false), line);

    // With many weeks, only every few get a label so they do not overlap.
    final every = (points.length / (width / 60)).ceil();
    final dot = Paint()..color = AppColors.primary;
    for (var i = 0; i < offsets.length; i++) {
      canvas.drawCircle(offsets[i], 4, dot);
      if (i % every == 0) {
        final label = _text(points[i].label, AppColors.muted);
        label.paint(canvas, Offset(offsets[i].dx - label.width / 2, size.height - 16));
      }
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.points != points || old.target != target;
}
