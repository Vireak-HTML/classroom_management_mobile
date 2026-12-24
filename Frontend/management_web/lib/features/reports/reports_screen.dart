import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/fields.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/table.dart';
import '../../widgets/tap.dart';
import '../branches/branches_api.dart';
import 'export_report.dart';
import 'reports_api.dart';
import 'schedule_report_dialog.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> with ApiScreen {
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _schedules = [];
  List<Map<String, dynamic>> _branches = [];
  List<({int? value, String label})> _terms = [];
  int? _termId;
  int? _branchId;

  static const _descriptions = {
    'attendance': 'Daily and weekly attendance with trends.',
    'academics': 'Averages and distribution by subject.',
    'enrollment': 'Students in each grade level, and who is new.',
    'finance': 'Fees billed, collected and outstanding.',
    'staff': 'Teachers, workload and leave.',
    'overview': 'Side-by-side branch performance.',
  };

  bool get _canExport => ApiService.instance.can('export_reports');

  /// Two of the reports include money, so they follow the "View finance" switch.
  List<String> get _types => [
        for (final type in kReportTitles.keys)
          if (ApiService.instance.can('view_finance', view: true) || (type != 'finance' && type != 'overview')) type,
      ];

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final (reports, schedules, branches, terms) = await (
      api.getReports(),
      _canExport ? api.getReportSchedules() : Future.value(<Map<String, dynamic>>[]),
      api.getBranches(),
      loadTermOptions(),
    ).wait;
    return () {
      _reports = reports;
      _schedules = schedules;
      _branches = branches;
      _terms = terms;
    };
  }

  Future<void> _generate(String type) async {
    Map<String, dynamic> report = {};
    final created = await submit(() async {
      report = await ApiService.instance.createReport(reportType: type, branchId: _branchId, termId: _termId);
    });
    if (created && mounted) _open(report);
  }

  void _open(Map<String, dynamic> report) => context.openInSection('/director/reports/${report['id']}');

  Future<void> _schedule() async {
    final schedule = await showScheduleReportDialog(context, types: _types);
    if (schedule == null) return;
    await submit(
      () => ApiService.instance.createReportSchedule({...schedule, 'branch_id': _branchId}),
      success: 'Schedule saved. The report will be emailed to ${schedule['recipient_email']}.',
      reload: true,
    );
  }

  void _removeSchedule(Map<String, dynamic> s) => submit(
        () => ApiService.instance.deleteReportSchedule(asInt(s['id'])!),
        success: 'Schedule removed.',
        reload: true,
      );

  static String _scope(Map<String, dynamic> r) => relationName(r['branch'], 'All branches');

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Reports',
        subtitle: ApiService.instance.isDirector
            ? 'Create and download reports for any branch'
            : _canExport
                ? 'Create and download reports for your branch'
                : 'Create reports for your branch',
        actions: [
          if (_canExport)
            AppButton(
              'Schedule report',
              icon: Icons.schedule_rounded,
              onPressed: busy || loading ? null : _schedule,
            ),
        ],
        child: content(
          () => AppStack(
            children: [
              _options(),
              AppGrid(minWidth: 280, children: [for (final type in _types) _reportCard(type)]),
              _recent(),
              if (_schedules.isNotEmpty) _scheduled(),
            ],
          ),
        ),
      );

  Widget _options() {
    final isDirector = ApiService.instance.isDirector;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDirector ? 560 : 270),
        child: AppSplit.fields(
          children: [
            AppDropdown<int?>(
              label: 'Dates',
              value: _termId,
              items: _terms,
              onChanged: (v) => setState(() => _termId = v),
            ),
            if (isDirector)
              AppDropdown<int?>(
                label: 'Branch',
                value: _branchId,
                items: [(value: null, label: 'All branches'), ...branchOptions(_branches)],
                onChanged: (v) => setState(() => _branchId = v),
              ),
          ],
        ),
      ),
    );
  }

  /// Read as one button by a screen reader, so "Generate" says which report.
  Widget _reportCard(String type) => MergeSemantics(
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 14,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(kReportTitles[type]!, style: AppText.strong),
                  Text(_descriptions[type]!, style: AppText.muted),
                ],
              ),
              AppButton.soft('Generate', dense: true, onPressed: busy ? null : () => _generate(type)),
            ],
          ),
        ),
      );

  Widget _recent() => AppSection(
        title: 'Recent reports',
        child: AppTable(
          caption: 'Recent reports',
          columns: [
            const AppColumn('Report', flex: 3),
            const AppColumn('Scope'),
            const AppColumn('Generated by'),
            const AppColumn('Date'),
            if (_canExport) const AppColumn('File'),
          ],
          empty: 'No reports yet. Generate one above.',
          rows: [
            for (final r in _reports)
              AppRow(
                onTap: () => _open(r),
                [
                  textOr(r['title']),
                  _scope(r),
                  relationName(r['creator']),
                  formatShortDate(r['created_at'] as String?),
                  if (_canExport)
                    AppLink('Download', onPressed: busy ? null : () => submit(() => downloadReportCsv(r))),
                ],
              ),
          ],
        ),
      );

  Widget _scheduled() => AppSection(
        title: 'Scheduled reports',
        note: 'Emailed automatically with the CSV file attached.',
        child: AppTable(
          caption: 'Scheduled reports',
          columns: const [
            AppColumn('Report', flex: 3),
            AppColumn('Scope'),
            AppColumn('When', flex: 3),
            AppColumn('Next'),
            AppColumn('Send to', flex: 3),
            AppColumn('Action'),
          ],
          empty: '',
          rows: [
            for (final s in _schedules)
              AppRow([
                kReportTitles[s['report_type']] ?? textOr(s['report_type']),
                _scope(s),
                '${kReportFrequencies[s['frequency']] ?? s['frequency']}, ${s['day']} ${s['time']}',
                s['next_run_at'] == null
                    ? 'After the next term is set'
                    : formatShortDate(s['next_run_at'] as String?),
                textOr(s['recipient_email']),
                AppLink('Remove', onPressed: busy ? null : () => _removeSchedule(s)),
              ]),
          ],
        ),
      );
}
