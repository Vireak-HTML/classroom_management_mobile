import 'package:material_ui/material_ui.dart';

Future<bool?> showDeleteClassDialog(
  BuildContext context, {
  String className = 'AP Biology',
  int studentCount = 50,
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
    builder: (context) => DeleteClassDialog(
      className: className,
      studentCount: studentCount,
    ),
  );
}

class DeleteClassDialog extends StatelessWidget {
  final String className;
  final int studentCount;

  const DeleteClassDialog({
    super.key,
    this.className = 'AP Biology',
    this.studentCount = 50,
  });

  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _lightBlueBg = Color(0xFFD6E4FF);
  static const Color _dangerRed = Color(0xFFB91C1C);
  static const Color _dangerBg = Color(0xFFFEE2E2);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF475569);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: _dangerBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text(
                '!',
                style: TextStyle(
                  color: _dangerRed,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Delete $className?',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "This permanently removes the class, its assignments and grades for $studentCount students. This can't be undone.",
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                color: _textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _lightBlueBg,
                        foregroundColor: _primaryBlue,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dangerRed,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}