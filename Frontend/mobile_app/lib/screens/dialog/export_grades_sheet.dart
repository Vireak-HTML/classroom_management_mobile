import 'package:material_ui/material_ui.dart';

enum ExportFormat { pdf, xlsx, csv }

class ExportGradesOptions {
  final ExportFormat format;
  final bool includeAttendance;

  const ExportGradesOptions({
    required this.format,
    required this.includeAttendance,
  });
}

Future<ExportGradesOptions?> showExportGradesSheet(BuildContext context) {
  return showModalBottomSheet<ExportGradesOptions>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
    builder: (context) => const ExportGradesSheet(),
  );
}

class ExportGradesSheet extends StatefulWidget {
  const ExportGradesSheet({super.key});

  @override
  State<ExportGradesSheet> createState() => _ExportGradesSheetState();
}

class _ExportGradesSheetState extends State<ExportGradesSheet> {
  ExportFormat _selectedFormat = ExportFormat.pdf;
  bool _includeAttendance = true;

  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _borderGray = Color(0xFF94A3B8);
  static const Color _dividerColor = Color(0xFFF1F5F9);
  static const Color _handleColor = Color(0xFFCBD5E1);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: _handleColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              'Export grades',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildRadioRow('PDF report', ExportFormat.pdf),
                  const Divider(height: 1, thickness: 1, color: _dividerColor),
                  _buildRadioRow('Excel (.xlsx)', ExportFormat.xlsx),
                  const Divider(height: 1, thickness: 1, color: _dividerColor),
                  _buildRadioRow('CSV', ExportFormat.csv),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: InkWell(
                onTap: () =>
                    setState(() => _includeAttendance = !_includeAttendance),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Include attendance',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: _textDark,
                          ),
                        ),
                      ),
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color:
                              _includeAttendance ? _primaryBlue : Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color:
                                _includeAttendance ? _primaryBlue : _borderGray,
                            width: 1.6,
                          ),
                        ),
                        child: _includeAttendance
                            ? const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 16,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop(
                    ExportGradesOptions(
                      format: _selectedFormat,
                      includeAttendance: _includeAttendance,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Export',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioRow(String label, ExportFormat format) {
    final isSelected = _selectedFormat == format;

    return InkWell(
      onTap: () => setState(() => _selectedFormat = format),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _textDark,
                ),
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? _primaryBlue : _textMuted,
                  width: 2,
                ),
              ),
              padding: const EdgeInsets.all(3.5),
              child: isSelected
                  ? const DecoratedBox(
                      decoration: BoxDecoration(
                        color: _primaryBlue,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}