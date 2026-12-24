import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'tap.dart';

class AppCard extends StatelessWidget {
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool selected;
  final Widget child;

  const AppCard({
    super.key,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.selected = false,
    required this.child,
  });

  static const _radius = 12.0;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
          side: selected
              ? const BorderSide(color: AppColors.primary, width: 2)
              : const BorderSide(color: AppColors.border),
        ),
        child: AppTap(
          onTap: onTap,
          radius: _radius,
          child: Padding(padding: padding, child: child),
        ),
      );
}

class AppHeading extends StatelessWidget {
  final String text;

  const AppHeading(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, headingLevel: 2, child: Text(text, style: AppText.heading));
}

/// A card with a heading, the building block of most pages.
class AppSection extends StatelessWidget {
  final String title;
  final String? note;

  /// Sits at the right end of the heading, such as a button or a pill.
  final Widget? trailing;
  final Widget child;

  const AppSection({super.key, required this.title, this.note, this.trailing, required this.child});

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [AppHeading(title), ?trailing],
            ),
            if (note != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(note!, style: AppText.muted)),
            const SizedBox(height: 16),
            child,
          ],
        ),
      );
}
