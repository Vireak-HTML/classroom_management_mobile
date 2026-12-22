import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import '../services/browser.dart';
import 'director_widgets.dart';

/// Every term of every academic year, for "Date range" and "Term" lists.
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
Future<void> exportReportWithDialog(BuildContext context, {required String reportType, int? branchId}) async {
  final terms = await loadTermOptions();
  if (!context.mounted) return;
  final options = await showDialog<WebExportOptions>(
    context: context,
    barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
    builder: (_) => WebExportReportDialog(terms: terms),
  );
  if (options == null) return;
  final export = await ApiService.instance.exportReport(
    reportType: reportType,
    format: 'csv',
    branchId: branchId,
    termId: options.termId,
  );
  await downloadReportCsv({'id': export['report_id'], 'title': '$reportType report'});
  if (context.mounted) showMessage(context, 'Report downloaded.');
}

class WebExportOptions {
  final int? termId;

  const WebExportOptions({required this.termId});
}

class WebExportReportDialog extends StatefulWidget {
  final List<({int? value, String label})> terms;

  const WebExportReportDialog({super.key, required this.terms});

  @override
  State<WebExportReportDialog> createState() => _WebExportReportDialogState();
}

class _WebExportReportDialogState extends State<WebExportReportDialog> {
  int? _termId;

  @override
  Widget build(BuildContext context) {
    return DirectorDialog(
      title: 'Export report',
      actions: [
        DirectorButton.soft('Cancel', onPressed: () => Navigator.of(context).pop()),
        DirectorButton(
          'Export',
          onPressed: () => Navigator.of(context).pop(WebExportOptions(termId: _termId)),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DirectorDropdown<int?>(
            label: 'Date range',
            value: _termId,
            items: widget.terms,
            onChanged: (v) => setState(() => _termId = v),
          ),
          const SizedBox(height: 12),
          const Text('The file is a CSV, which opens in Excel and Google Sheets.', style: kMutedStyle),
        ],
      ),
    );
  }
}
