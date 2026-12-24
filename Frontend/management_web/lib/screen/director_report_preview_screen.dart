import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_academics_screen.dart';
import 'director_shell.dart';
import 'director_widgets.dart';
import 'web_export_report_dialog.dart';

class DirectorReportPreviewScreen extends StatefulWidget {
  const DirectorReportPreviewScreen({super.key});

  @override
  State<DirectorReportPreviewScreen> createState() => _DirectorReportPreviewScreenState();
}

class _DirectorReportPreviewScreenState extends State<DirectorReportPreviewScreen> with ApiScreen {
  Map<String, dynamic> _report = {};

  static const _percentKeys = {
    'attendance',
    'average_attendance',
    'late',
    'absent',
    'target',
    'average',
    'average_grade',
    'collection_rate',
  };
  static const _moneyKeys = {'billed', 'collected', 'outstanding'};

  @override
  Future<VoidCallback> fetch() async {
    final id = routeId(context);
    if (id == null) throw const ApiException(404, 'Open a report from the Reports page first.');
    final report = await ApiService.instance.getReport(id);
    return () => _report = report;
  }

  /// "average_grade" becomes "Average grade".
  static String _label(String key) {
    final words = key.replaceAll('_', ' ');
    return words[0].toUpperCase() + words.substring(1);
  }

  static String _format(String key, dynamic value) {
    if (_percentKeys.contains(key)) return percentText(value);
    if (_moneyKeys.contains(key)) return moneyText(value);
    if (key == 'role') return humanizeRole(value as String?);
    return textOr(value);
  }

  String get _period {
    final from = _report['from_date'];
    final to = _report['to_date'];
    if (from == null && to == null) return 'All dates';
    return '${dateText(from)} to ${dateText(to)}';
  }

  @override
  Widget build(BuildContext context) {
    final ready = _report.isNotEmpty;
    return DirectorShell(
      activeNav: 'Reports',
      title: ready ? textOr(_report['title']) : 'Report',
      subtitle: ready ? '$_period · ${relationName(_report['branch'], 'All branches')}' : 'Reports / Preview',
      headerAction: ready && ApiService.instance.can('export_reports')
          ? DirectorButton(
              busy ? 'Downloading...' : 'Download CSV',
              onPressed: busy ? null : () => submit(() => downloadReportCsv(_report), success: 'Report downloaded.'),
            )
          : null,
      child: content(() {
        final data = asMap(_report['data']);
        final summary = asMap(data['summary']);
        final isAttendance = _report['type'] == 'attendance';
        return Column(
          children: [
            DirectorCardRow(children: isAttendance ? _attendanceTiles(summary) : _tiles(summary)),
            const SizedBox(height: 18),
            if (isAttendance) ...[
              DirectorCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DirectorHeading('Attendance trend'),
                    const SizedBox(height: 20),
                    AttendanceTrendChart(trend: asMaps(data['trend']), target: asNum(summary['target']) ?? 95),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
            if (summary['grade_distribution'] is List) ...[
              GradeDistributionCard(distribution: asMaps(summary['grade_distribution'])),
              const SizedBox(height: 18),
            ],
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DirectorHeading(isAttendance ? 'By branch' : 'Details'),
                  const SizedBox(height: 16),
                  _table(data),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  List<Widget> _tiles(Map<String, dynamic> summary) => [
        for (final e in summary.entries)
          if (e.value is! Map && e.value is! List)
            DirectorStatCard(label: _label(e.key), value: _format(e.key, e.value)),
      ];

  List<Widget> _attendanceTiles(Map<String, dynamic> summary) {
    final average = asNum(summary['average_attendance']);
    final target = asNum(summary['target']);
    final best = asMap(summary['best_branch']);
    final lowest = asMap(summary['lowest_branch']);
    final onTarget = average != null && target != null && average >= target;
    return [
      DirectorStatCard(
        label: 'Average attendance',
        value: percentText(average),
        note: 'no attendance recorded',
        pill: average == null
            ? null
            : DirectorPill(
                text: 'Target ${percentText(target)}',
                bgColor: onTarget ? DirectorColors.greenBg : DirectorColors.redBg,
                textColor: onTarget ? DirectorColors.greenText : DirectorColors.redText,
              ),
      ),
      DirectorStatCard(
        label: 'Best branch',
        value: percentText(best['attendance']),
        pill: best.isEmpty
            ? null
            : DirectorPill(
                text: textOr(best['branch']),
                bgColor: DirectorColors.greenBg,
                textColor: DirectorColors.greenText,
              ),
      ),
      DirectorStatCard(
        label: 'Lowest branch',
        value: percentText(lowest['attendance']),
        pill: lowest.isEmpty
            ? null
            : DirectorPill(
                text: textOr(lowest['branch']),
                bgColor: DirectorColors.redBg,
                textColor: DirectorColors.redText,
              ),
      ),
      DirectorStatCard(
        label: 'Days below target',
        value: '${asInt(summary['days_below_target']) ?? 0}',
        note: 'in this period',
      ),
    ];
  }

  Widget _table(Map<String, dynamic> data) {
    final columns = [for (final c in (data['columns'] as List? ?? const [])) '$c'];
    return DirectorTable(
      columns: [
        for (var i = 0; i < columns.length; i++) (label: _label(columns[i]), flex: i == 0 ? 3 : 2),
      ],
      emptyMessage: 'Nothing to show for this period.',
      rows: [
        for (final row in asMaps(data['rows']))
          DirectorTableRow([
            for (var i = 0; i < columns.length; i++) _cell(columns[i], row, isFirst: i == 0),
          ]),
      ],
    );
  }

  Widget _cell(String column, Map<String, dynamic> row, {required bool isFirst}) {
    final value = row[column];
    if (column == 'status') return statusPillFor(value as String?);
    if (column == 'attendance') {
      final target = asNum(row['target']);
      return DirectorPercentCell(value, low: target != null && (asNum(value) ?? target) < target);
    }
    return Text(_format(column, value), style: isFirst ? kCellBoldStyle : kCellStyle);
  }
}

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
        child: Center(child: Text('No attendance recorded in this period.', style: kMutedStyle)),
      );
    }
    return Semantics(
      label: 'Weekly attendance: ${points.map((p) => '${p.label} ${percentText(p.value)}').join(', ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '- - -  Target ${percentText(target)}',
            style: const TextStyle(fontSize: 11, color: _TrendPainter.targetColor),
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
  static const targetColor = Color(0xFFB45309);

  final List<({String label, double value})> points;
  final double target;
  final TextStyle baseStyle;

  _TrendPainter(this.points, this.target, this.baseStyle);

  TextPainter _text(String text, Color color) => TextPainter(
        text: TextSpan(text: text, style: baseStyle.copyWith(fontSize: 10.5, color: color)),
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
      ..color = DirectorColors.borderGray
      ..strokeWidth = 1;
    for (var v = maxY; v >= minY; v -= gridStep) {
      canvas.drawLine(Offset(left, yFor(v)), Offset(left + width, yFor(v)), grid);
      final label = _text(percentText(v), DirectorColors.textMuted);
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
      ..color = DirectorColors.primaryBlue
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    canvas.drawPath(Path()..addPolygon(offsets, false), line);

    // With many weeks, only every few get a label so they do not overlap.
    final every = (points.length / (width / 60)).ceil();
    final dot = Paint()..color = DirectorColors.primaryBlue;
    for (var i = 0; i < offsets.length; i++) {
      canvas.drawCircle(offsets[i], 4, dot);
      if (i % every == 0) {
        final label = _text(points[i].label, DirectorColors.textMuted);
        label.paint(canvas, Offset(offsets[i].dx - label.width / 2, size.height - 16));
      }
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.points != points || old.target != target;
}
