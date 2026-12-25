import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    required this.onPressed,
    this.secondary = false,
    this.danger = false,
    this.compact = false,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool danger;

  /// As wide as its text, for use inside a card.
  final bool compact;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        // A compact button still reacts to a touch in the 48 pixels around it.
        minimumSize: compact ? const Size(64, 40) : const Size.fromHeight(52),
        padding: EdgeInsets.symmetric(horizontal: compact ? Space.l : Space.m, vertical: Space.s),
        backgroundColor: danger ? AppColors.light.danger : (secondary ? c.primaryContainer : c.primary),
        foregroundColor: secondary ? c.primaryText : Colors.white,
        disabledBackgroundColor: c.track,
        disabledForegroundColor: c.onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.s)),
        textStyle: compact ? context.text.labelLarge : context.text.titleMedium,
      ),
      child: busy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: c.primaryText, semanticsLabel: label),
            )
          : Text(label, textAlign: TextAlign.center),
    );
  }
}

class LinkButton extends StatelessWidget {
  const LinkButton(this.label, {required this.onPressed, this.icon, super.key});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => icon == null
      ? TextButton(onPressed: onPressed, child: Text(label))
      : TextButton.icon(onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(label));
}

/// The one thing a list page is for, such as adding to the list. Says so in words.
class AppFab extends StatelessWidget {
  const AppFab(this.label, {required this.onPressed, this.icon = Icons.add, super.key});

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
        heroTag: null,
        onPressed: onPressed,
        tooltip: label,
        icon: Icon(icon),
        label: Text(label),
      );
}
