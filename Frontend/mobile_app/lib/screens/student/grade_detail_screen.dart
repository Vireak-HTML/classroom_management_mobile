import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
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
        title: 'Grade Breakdown',
        subtitle: textOr(widget.schoolClass['name']),
        onRefresh: reload,
        children: content(() {
          final top = asInt(_data['top_percent']);
          final recent = asMaps(_data['recent']);
          final progress = asMaps(_data['term_progress']);
          final visible = asBool(_data['grades_visible']);
          return [
            GradeHero(
              label: joinText(['Current grade', if (top != null && top <= 50) 'top $top%']),
              grade: _data['average_grade'],
              letter: _data['letter'],
              visible: visible,
              detail: '${asInt(_data['completed']) ?? 0} of ${plural(asInt(_data['total']) ?? 0, 'assignment')} completed',
            ),
            // A line needs at least two months.
            if (progress.length > 1)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Space.m,
                  children: [const CardTitle('Progress'), ProgressChart(points: progress)],
                ),
              ),
            if (visible) const SectionTitle('Graded work'),
            if (visible && recent.isEmpty) const Note('Nothing has been graded yet.'),
            for (final g in recent) _card(g),
          ];
        }),
      );

  Widget _card(Json g) {
    final graded = parseTime(g['graded_at']);
    final feedback = textOr(g['feedback']);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.xs,
        children: [
          CardTitle(
            textOr(g['title']),
            end: Text(
              joinText([percentText(g['percent']), g['letter']], ' '),
              style: context.text.titleMedium!.copyWith(color: context.colors.primaryText),
            ),
          ),
          Note(joinText([
            '${numberText(g['score'])} of ${numberText(g['points'])} points',
            if (graded != null) dayText(graded),
          ])),
          if (feedback.isNotEmpty) Padding(padding: const EdgeInsets.only(top: Space.s), child: QuoteBox(feedback)),
        ],
      ),
    );
  }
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
          const SizedBox(height: Space.s),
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
