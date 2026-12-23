import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';
import 'web_export_report_dialog.dart';
import 'web_schedule_report_dialog.dart';

class DirectorReportsScreen extends StatefulWidget {
  const DirectorReportsScreen({super.key});

  @override
  State<DirectorReportsScreen> createState() => _DirectorReportsScreenState();
}

class _DirectorReportsScreenState extends State<DirectorReportsScreen> with ApiScreen {
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _schedules = [];
  List<Map<String, dynamic>> _branches = [];
  List<({int? value, String label})> _terms = [(value: null, label: 'All dates')];
  int? _termId;
  int? _branchId;

  bool get _canExport => ApiService.instance.can('export_reports');

  /// These two include money, so they follow the "View finance" switch.
  List<String> get _types => [
        for (final type in kReportTitles.keys)
          if (ApiService.instance.can('view_finance', view: true) || (type != 'finance' && type != 'overview')) type,
      ];

  static const _descriptions = {
    'attendance': 'Daily and weekly attendance with trends.',
    'academics': 'Averages and distribution by subject.',
    'enrollment': 'Students in each grade level, and who is new.',
    'finance': 'Fees billed, collected and outstanding.',
    'staff': 'Teachers, workload and leave.',
    'overview': 'Side-by-side branch performance.',
  };

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final termOptions = loadTermOptions();
    final results = await Future.wait<Object>([
      api.getReports(),
      _canExport ? api.getReportSchedules() : Future.value(<Map<String, dynamic>>[]),
      api.getBranches(),
      termOptions,
    ]);
    final terms = await termOptions;
    return () {
      _reports = asMaps(results[0]);
      _schedules = asMaps(results[1]);
      _branches = asMaps(results[2]);
      _terms = terms;
    };
  }

  Future<void> _generate(String type) async {
    Map<String, dynamic>? report;
    await submit(() async {
      report = await ApiService.instance.createReport(reportType: type, branchId: _branchId, termId: _termId);
    });
    if (report != null && mounted) await _preview(report!);
  }

  Future<void> _preview(Map<String, dynamic> report) async {
    await Navigator.of(context).pushNamed('/director/reports/preview', arguments: report['id']);
    if (mounted) load(quiet: true);
  }

  Future<void> _schedule() async {
    final schedule = await showWebScheduleReportDialog(context);
    if (schedule == null) return;
    final saved = await submit(
      () => ApiService.instance.createReportSchedule({...schedule, 'branch_id': _branchId}),
      success: 'Schedule saved. The report will be emailed to ${schedule['recipient_email']}.',
    );
    if (saved && mounted) load(quiet: true);
  }

  Future<void> _removeSchedule(Map<String, dynamic> s) async {
    final removed = await submit(
      () => ApiService.instance.deleteReportSchedule(asInt(s['id'])!),
      success: 'Schedule removed.',
    );
    if (removed && mounted) load(quiet: true);
  }

  static String _scope(Map<String, dynamic> r) => relationName(r['branch'], 'All branches');

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Reports',
      title: 'Reports',
      subtitle: ApiService.instance.isDirector
          ? 'Create and download reports for any branch'
          : _canExport
              ? 'Create and download reports for your branch'
              : 'Create reports for your branch',
      headerAction:
          _canExport ? DirectorButton('Schedule report', onPressed: busy || loading ? null : _schedule) : null,
      child: content(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                DirectorDropdown<int?>(
                  value: _termId,
                  items: _terms,
                  hint: 'All dates',
                  onChanged: (v) => setState(() => _termId = v),
                ),
                if (ApiService.instance.isDirector)
                  DirectorDropdown<int?>(
                    value: _branchId,
                    hint: 'All branches',
                    items: [
                      (value: null, label: 'All branches'),
                      for (final b in _branches) (value: asInt(b['id']), label: textOr(b['name'])),
                    ],
                    onChanged: (v) => setState(() => _branchId = v),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            GridView.extent(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              maxCrossAxisExtent: 320,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.35,
              children: [for (final type in _types) _reportCard(type)],
            ),
            const SizedBox(height: 18),
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DirectorHeading('Recent reports'),
                  const SizedBox(height: 16),
                  DirectorTable(
                    columns: const [
                      (label: 'Report', flex: 3),
                      (label: 'Scope', flex: 2),
                      (label: 'Generated by', flex: 2),
                      (label: 'Date', flex: 2),
                      (label: '', flex: 1),
                    ],
                    emptyMessage: 'No reports yet. Generate one above.',
                    rows: [
                      for (final r in _reports)
                        DirectorTableRow(
                          onTap: () => _preview(r),
                          [
                            Text(textOr(r['title']), style: kCellBoldStyle),
                            Text(_scope(r), style: kCellStyle),
                            Text(relationName(r['creator']), style: kCellStyle),
                            Text(formatShortDate(r['created_at'] as String?), style: kCellStyle),
                            if (_canExport)
                              _link('Download', () => submit(() => downloadReportCsv(r)))
                            else
                              const SizedBox(),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (_schedules.isNotEmpty) ...[
              const SizedBox(height: 18),
              DirectorCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DirectorHeading('Scheduled reports'),
                    const SizedBox(height: 4),
                    const Text('Emailed automatically with the CSV file attached.', style: kMutedStyle),
                    const SizedBox(height: 16),
                    DirectorTable(
                      columns: const [
                        (label: 'Report', flex: 3),
                        (label: 'Scope', flex: 2),
                        (label: 'When', flex: 3),
                        (label: 'Next', flex: 2),
                        (label: 'Send to', flex: 3),
                        (label: '', flex: 1),
                      ],
                      emptyMessage: '',
                      rows: [
                        for (final s in _schedules)
                          DirectorTableRow([
                            Text(kReportTitles[s['report_type']] ?? textOr(s['report_type']), style: kCellBoldStyle),
                            Text(_scope(s), style: kCellStyle),
                            Text(
                              '${kReportFrequencies[s['frequency']] ?? s['frequency']}, ${s['day']} ${s['time']}',
                              style: kCellStyle,
                            ),
                            Text(
                              s['next_run_at'] == null
                                  ? 'After the next term is set'
                                  : formatShortDate(s['next_run_at'] as String?),
                              style: kCellStyle,
                            ),
                            Text(textOr(s['recipient_email']), style: kCellStyle),
                            _link('Remove', () => _removeSchedule(s)),
                          ]),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _link(String label, VoidCallback onPressed) => TextButton(
        onPressed: busy ? null : onPressed,
        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 28)),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: kCellBoldStyle.copyWith(fontSize: 12.5, color: DirectorColors.primaryBlue),
        ),
      );

  Widget _reportCard(String type) => DirectorCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: DirectorColors.chipBlueBg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.bar_chart_rounded, color: DirectorColors.primaryBlue, size: 18),
            ),
            const SizedBox(height: 12),
            Text(kReportTitles[type]!, style: kCellBoldStyle.copyWith(fontSize: 14.5)),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                _descriptions[type]!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: kMutedStyle,
              ),
            ),
            DirectorButton.soft('Generate', dense: true, onPressed: busy ? null : () => _generate(type)),
          ],
        ),
      );
}
