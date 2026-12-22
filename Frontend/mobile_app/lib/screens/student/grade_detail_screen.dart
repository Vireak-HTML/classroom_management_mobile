import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';

class GradeDetailScreen extends StatefulWidget {
  const GradeDetailScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<GradeDetailScreen> createState() => _GradeDetailScreenState();
}

class _GradeDetailScreenState extends State<GradeDetailScreen> with Loads {
  Json _data = {};

  @override
  Future<VoidCallback> fetch() async {
    final data = asMap(await Api.instance.get('/classes/${widget.schoolClass['id']}/my-grades'));
    return () => _data = data;
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Grade',
        onRefresh: reload,
        children: content(() {
          final c = context.colors;
          final completed = asInt(_data['completed']) ?? 0;
          final total = asInt(_data['total']) ?? 0;
          final top = asInt(_data['top_percent']);
          final recent = asMaps(_data['recent']);
          final progress = asMaps(_data['term_progress']);
          final visible = asBool(_data['grades_visible']);
          return [
            AppCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  const SelfAvatar(size: 64),
                  const SizedBox(height: 12),
                  Text(
                    textOr(Api.instance.user?['name']),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: c.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Note(textOr(widget.schoolClass['name']), center: true),
                ],
              ),
            ),
            EvenRow(
              children: [
                if (visible)
                  StatTile(
                    value: percentText(_data['average_grade']),
                    label: top == null || top > 50 ? 'Current grade' : 'Current grade · top $top%',
                  ),
                StatTile(value: '$completed/$total', label: 'Completed'),
              ],
            ),
            if (!visible) const Note('Your teacher has hidden grades for this class.', center: true),
            // A line needs at least two months.
            if (progress.length > 1)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Progress', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.onSurface)),
                    const SizedBox(height: 14),
                    ProgressChart(points: progress),
                  ],
                ),
              ),
            if (visible) const SectionLabel('Graded work'),
            if (visible && recent.isEmpty) const Note('Nothing has been graded yet.'),
            for (final g in recent)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            textOr(g['title']),
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.onSurface),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${percentText(g['percent'])}  ${textOr(g['letter'])}',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.primaryText),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Note('${numberText(g['score'])} of ${numberText(g['points'])} points'
                        '${parseTime(g['graded_at']) == null ? '' : ' · ${dayText(parseTime(g['graded_at'])!)}'}'),
                    if (textOr(g['feedback']).isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: c.track, borderRadius: BorderRadius.circular(10)),
                        child: Text(textOr(g['feedback']), style: TextStyle(fontSize: 13, height: 1.4, color: c.onSurface)),
                      ),
                    ],
                  ],
                ),
              ),
          ];
        }),
      );
}

/// The average per month as a line.
class ProgressChart extends StatelessWidget {
  const ProgressChart({required this.points, super.key});

  /// `{month: "2026-11", average: 88.5}`, oldest first.
  final List<Json> points;

  static String _month(Json p) {
    final month = int.tryParse('${p['month']}'.split('-').last);
    return month == null ? '' : months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final values = [for (final p in points) (asNum(p['average']) ?? 0).toDouble()];
    return Semantics(
      label: [for (final (i, p) in points.indexed) '${_month(p)} ${percentText(values[i])}'].join(', '),
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: 90,
            width: double.infinity,
            child: CustomPaint(painter: _LinePainter(values, line: c.primaryText, grid: c.divider)),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (i, p) in points.indexed)
                Column(children: [Note(percentText(values[i])), Note(_month(p))]),
            ],
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.values, {required this.line, required this.grid});

  final List<double> values;
  final Color line;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final low = max(0, values.reduce(min) - 5);
    final range = max(1, min(100, values.reduce(max) + 5) - low);
    const inset = 16.0;
    final points = [
      for (final (i, v) in values.indexed)
        Offset(
          inset + (size.width - 2 * inset) * i / (values.length - 1),
          size.height - 6 - (size.height - 12) * (v - low) / range,
        ),
    ];
    final gridPaint = Paint()..color = grid;
    for (final y in [1.0, size.height / 2, size.height - 1]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    for (final point in points) {
      canvas.drawCircle(point, 4, Paint()..color = line);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.values != values || old.line != line;
}
