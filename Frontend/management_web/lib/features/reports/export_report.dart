import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/browser/browser.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../settings/settings_api.dart';
import 'reports_api.dart';

/// Every term of every academic year, to limit a report to one of them.
Future<List<({int? value, String label})>> loadTermOptions() async {
  final years = await ApiService.instance.getAcademicYears();
  return [
    (value: null, label: 'All dates'),
    for (final y in years)
      for (final t in asMaps(y['terms']))
        (value: asInt(t['id']), label: '${textOr(t['name'])}, ${textOr(y['label'])}'),
  ];
}

/// Saves a report that already exists as a CSV file.
Future<void> downloadReportCsv(Map<String, dynamic> report) async {
  final bytes = await ApiService.instance.downloadReport(asInt(report['id'])!);
  final name = textOr(report['title'], 'report').toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-');
  saveFile('$name-${isoDate(DateTime.now())}.csv', bytes);
}

/// Asks for the date range, then creates the report and downloads it.
Future<void> exportReportWithDialog(BuildContext context, {required String reportType}) async {
  final terms = await loadTermOptions();
  if (!context.mounted) return;
  final options = await showAppDialog<({int? termId})>(context, (_) => _ExportDialog(terms: terms));
  if (options == null) return;
  final export = await ApiService.instance.exportReport(reportType: reportType, termId: options.termId);
  await downloadReportCsv({'id': export['report_id'], 'title': '$reportType report'});
  if (context.mounted) showMessage(context, 'Report downloaded.');
}

class _ExportDialog extends StatefulWidget {
  final List<({int? value, String label})> terms;

  const _ExportDialog({required this.terms});

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  int? _termId;

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: 'Export report',
        action: 'Export',
        onSubmit: () => Navigator.of(context).pop((termId: _termId)),
        children: [
          AppDropdown<int?>(
            label: 'Dates',
            value: _termId,
            items: widget.terms,
            onChanged: (v) => setState(() => _termId = v),
          ),
          const Text('The file is a CSV, which opens in Excel and Google Sheets.', style: AppText.muted),
        ],
      );
}
