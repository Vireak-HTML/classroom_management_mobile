import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

enum _Kind { primary, soft, danger }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Shows a spinner and cannot be pressed, for example while saving.
  final bool busy;
  final bool dense;
  final _Kind _kind;

  const AppButton(this.label, {super.key, required this.onPressed, this.icon, this.busy = false, this.dense = false})
      : _kind = _Kind.primary;

  /// For everything next to the main action of a page.
  const AppButton.soft(this.label, {super.key, required this.onPressed, this.icon, this.busy = false, this.dense = false})
      : _kind = _Kind.soft;

  const AppButton.danger(this.label, {super.key, required this.onPressed, this.icon, this.busy = false, this.dense = false})
      : _kind = _Kind.danger;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (_kind) {
      _Kind.primary => (AppColors.primary, Colors.white),
      _Kind.soft => (AppColors.primarySoft, AppColors.primary),
      _Kind.danger => (AppColors.danger, Colors.white),
    };
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        padding: EdgeInsets.symmetric(horizontal: dense ? 14 : 18),
        minimumSize: Size(0, dense ? 36 : 42),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          if (busy)
            const SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.muted),
            )
          else if (icon != null)
            Icon(icon, size: 18),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
