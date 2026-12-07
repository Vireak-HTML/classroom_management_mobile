import 'package:material_ui/material_ui.dart';

class WebExportOptions {
  final String format;
  final String dateRange;
  final bool includeCharts;

  const WebExportOptions({
    required this.format,
    required this.dateRange,
    required this.includeCharts,
  });
}

Future<WebExportOptions?> showWebExportReportDialog(BuildContext context) {
  return showDialog<WebExportOptions>(
    context: context,
    barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
    builder: (context) => const WebExportReportDialog(),
  );
}

class WebExportReportDialog extends StatefulWidget {
  const WebExportReportDialog({super.key});

  @override
  State<WebExportReportDialog> createState() => _WebExportReportDialogState();
}

class _WebExportReportDialogState extends State<WebExportReportDialog> {
  String _selectedFormat = 'PDF';
  String _selectedRange = 'Fall 2026';
  bool _includeCharts = true;

  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _lightBlueBg = Color(0xFFD6E4FF);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _borderGray = Color(0xFFCBD5E1);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Export report',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Format',
                style: TextStyle(fontSize: 12.5, color: _textMuted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['PDF', 'Excel', 'CSV'].map((fmt) {
                  final selected = _selectedFormat == fmt;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedFormat = fmt),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? _primaryBlue : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: selected
                            ? null
                            : Border.all(color: _borderGray),
                      ),
                      child: Text(
                        fmt,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : _textDark,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text(
                'Date range',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _borderGray),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedRange,
                    isExpanded: true,
                    style: const TextStyle(fontSize: 13, color: _textDark),
                    items: const [
                      DropdownMenuItem(
                        value: 'Fall 2026',
                        child: Text('Fall 2026'),
                      ),
                      DropdownMenuItem(
                        value: 'Spring 2026',
                        child: Text('Spring 2026'),
                      ),
                      DropdownMenuItem(
                        value: 'Full Year 2026',
                        child: Text('Full Year 2026'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedRange = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () => setState(() => _includeCharts = !_includeCharts),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Include charts',
                        style: TextStyle(fontSize: 13.5, color: _textDark),
                      ),
                    ),
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: _includeCharts ? _primaryBlue : Colors.white,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: _includeCharts ? _primaryBlue : _textMuted,
                          width: 1.5,
                        ),
                      ),
                      child: _includeCharts
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 14,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _lightBlueBg,
                      foregroundColor: _primaryBlue,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop(
                        WebExportOptions(
                          format: _selectedFormat,
                          dateRange: _selectedRange,
                          includeCharts: _includeCharts,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Export',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}