import 'package:material_ui/material_ui.dart';

enum PhotoAction { takePhoto, chooseFromLibrary, removePhoto }

Future<PhotoAction?> showChangePhotoSheet(BuildContext context) {
  return showModalBottomSheet<PhotoAction>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
    builder: (context) => const ChangePhotoSheet(),
  );
}

class ChangePhotoSheet extends StatelessWidget {
  const ChangePhotoSheet({super.key});

  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _lightBlueBg = Color(0xFFD6E4FF);
  static const Color _dangerRed = Color(0xFFB91C1C);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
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
              'Change photo',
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
                  _buildOptionRow(
                    label: 'Take photo',
                    showChevron: true,
                    onTap: () =>
                        Navigator.of(context).pop(PhotoAction.takePhoto),
                  ),
                  const Divider(height: 1, thickness: 1, color: _dividerColor),
                  _buildOptionRow(
                    label: 'Choose from library',
                    showChevron: true,
                    onTap: () => Navigator.of(context)
                        .pop(PhotoAction.chooseFromLibrary),
                  ),
                  const Divider(height: 1, thickness: 1, color: _dividerColor),
                  _buildOptionRow(
                    label: 'Remove photo',
                    textColor: _dangerRed,
                    showChevron: false,
                    onTap: () =>
                        Navigator.of(context).pop(PhotoAction.removePhoto),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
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

  Widget _buildOptionRow({
    required String label,
    Color textColor = _textDark,
    required bool showChevron,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
            if (showChevron)
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _textMuted,
              ),
          ],
        ),
      ),
    );
  }
}