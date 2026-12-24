import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/states.dart';
import '../../widgets/stats.dart';
import '../../widgets/table.dart';
import '../academics/grade_distribution_card.dart';
import 'attendance_trend_chart.dart';
import 'export_report.dart';
import 'reports_api.dart';

class ReportScreen extends StatefulWidget {
  final int reportId;

  const ReportScreen({super.key, required this.reportId});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> with ApiScreen {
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

  Map<String, dynamic> _report = {};

  @override
  Widget get skeleton => const AppLoading(stats: 4);

  @override
  Future<VoidCallback> fetch() async {
    final report = await ApiService.instance.getReport(widget.reportId);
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
  Widget build(BuildContext context) => AppPage(
        title: textOr(_report['title'], 'Report'),
        subtitle: _report.isEmpty ? null : '$_period · ${relationName(_report['branch'], 'All branches')}',
        parents: const [(label: 'Reports', path: '/director/reports')],
        actions: [
          if (_report.isNotEmpty && ApiService.instance.can('export_reports'))
            AppButton(
              'Download CSV',
              icon: Icons.download_rounded,
              busy: busy,
              onPressed: () => submit(() => downloadReportCsv(_report), success: 'Report downloaded.'),
            ),
        ],
        child: content(() {
          final data = asMap(_report['data']);
          final summary = asMap(data['summary']);
          final isAttendance = _report['type'] == 'attendance';
          return AppStack(
            children: [
              AppGrid(children: isAttendance ? _attendanceTiles(summary) : _tiles(summary)),
              if (isAttendance)
                AppSection(
                  title: 'Attendance trend',
                  child: AttendanceTrendChart(trend: asMaps(data['trend']), target: asNum(summary['target']) ?? 95),
                ),
              if (summary['grade_distribution'] is List)
                GradeDistributionCard(distribution: asMaps(summary['grade_distribution'])),
              AppSection(title: isAttendance ? 'By branch' : 'Details', child: _table(data)),
            ],
          );
        }),
      );

  List<Widget> _tiles(Map<String, dynamic> summary) => [
        for (final e in summary.entries)
          if (e.value is! Map && e.value is! List) StatCard(label: _label(e.key), value: _format(e.key, e.value)),
      ];

  List<Widget> _attendanceTiles(Map<String, dynamic> summary) {
    final average = asNum(summary['average_attendance']);
    final target = asNum(summary['target']);
    final best = asMap(summary['best_branch']);
    final lowest = asMap(summary['lowest_branch']);
    final onTarget = average != null && target != null && average >= target;
    return [
      StatCard(
        label: 'Average attendance',
        value: percentText(average),
        pill: average == null
            ? null
            : AppPill('Target ${percentText(target)}', tone: onTarget ? Tone.success : Tone.danger),
        note: average == null ? 'no attendance recorded' : null,
      ),
      StatCard(
        label: 'Best branch',
        value: percentText(best['attendance']),
        pill: best.isEmpty ? null : AppPill(textOr(best['branch']), tone: Tone.success),
      ),
      StatCard(
        label: 'Lowest branch',
        value: percentText(lowest['attendance']),
        pill: lowest.isEmpty ? null : AppPill(textOr(lowest['branch']), tone: Tone.danger),
      ),
      StatCard(
        label: 'Days below target',
        value: '${asInt(summary['days_below_target']) ?? 0}',
        note: 'in this period',
      ),
    ];
  }

  Widget _table(Map<String, dynamic> data) {
    final keys = asTexts(data['columns']);
    final rows = asMaps(data['rows']);
    return AppTable(
      caption: textOr(_report['title'], 'Report'),
      columns: [
        for (final (i, key) in keys.indexed)
          AppColumn(
            _label(key),
            flex: i == 0 || key == 'attendance' ? 3 : 2,
            number: key != 'attendance' && rows.any((row) => row[key] is num),
          ),
      ],
      empty: 'Nothing to show for this period.',
      rows: [
        for (final row in rows) AppRow([for (final key in keys) _cell(key, row)]),
      ],
    );
  }

  Object _cell(String key, Map<String, dynamic> row) {
    final value = row[key];
    if (key == 'status') return StatusPill(value as String?);
    if (key == 'attendance') {
      final target = asNum(row['target']);
      return PercentBar(value, low: target != null && (asNum(value) ?? target) < target);
    }
    return _format(key, value);
  }
}
