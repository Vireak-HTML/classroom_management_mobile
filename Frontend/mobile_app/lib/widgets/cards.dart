import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'labels.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(Space.l),
    this.accent,
    this.color,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;

  /// Draws a colored edge on the left, such as a class color.
  final Color? accent;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(Corner.m);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: color ?? c.card,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              SizedBox(width: double.infinity, child: Padding(padding: padding, child: child)),
              if (accent != null) Positioned(left: 0, top: 0, bottom: 0, width: 4, child: ColoredBox(color: accent!)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rows in one card with a thin line between them.
class ListCard extends StatelessWidget {
  const ListCard({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (i, child) in children.indexed) ...[if (i > 0) const Divider(), child],
          ],
        ),
      );
}

/// The title of a card with something short at the end of the line, such as points or a grade.
class CardTitle extends StatelessWidget {
  const CardTitle(this.title, {this.end, super.key});

  final String title;
  final Widget? end;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.m,
        children: [Expanded(child: Text(title, style: context.text.titleMedium)), ?end],
      );
}

/// What someone wrote about a piece of work: feedback from the teacher or a note from the student.
class QuoteBox extends StatelessWidget {
  const QuoteBox(this.text, {this.from, super.key});

  final String text;

  /// Who wrote it, such as "Feedback".
  final String? from;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Space.m),
        decoration: BoxDecoration(color: context.colors.track, borderRadius: BorderRadius.circular(Corner.s)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.xs,
          children: [
            if (from != null) Text(from!, style: context.text.labelMedium!.copyWith(color: context.colors.onSurfaceVariant)),
            Text(text, style: context.text.bodyMedium),
          ],
        ),
      );
}

/// The blue card at the top of a page, with what the page is about.
class HeroCard extends StatelessWidget {
  const HeroCard({
    this.eyebrow = '',
    this.title = '',
    this.suffix = '',
    this.detail = '',
    this.figure = false,
    this.trailing,
    this.children = const [],
    super.key,
  });

  /// The small line above the title.
  final String eyebrow;
  final String title;

  /// Smaller text after the title, such as the letter that goes with a grade.
  final String suffix;
  final String detail;

  /// Whether the title is a number to see from a distance.
  final bool figure;

  /// An icon button in the corner.
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = context.text.apply(bodyColor: Colors.white, displayColor: Colors.white);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Corner.m),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.light.primary, AppColors.light.primaryText],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: DefaultTextStyle(
              style: text.bodyMedium!,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.xs,
                children: [
                  if (eyebrow.isNotEmpty) Text(eyebrow, style: text.labelLarge),
                  if (title.isNotEmpty)
                    Text.rich(
                      TextSpan(
                        text: title,
                        children: [if (suffix.isNotEmpty) TextSpan(text: '  $suffix', style: text.titleLarge)],
                      ),
                      style: figure ? text.displaySmall : text.headlineSmall,
                    ),
                  if (detail.isNotEmpty) Text(detail),
                  ...children,
                ],
              ),
            ),
          ),
          if (trailing != null)
            IconButtonTheme(
              data: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: Colors.white)),
              child: trailing!,
            ),
        ],
      ),
    );
  }
}

/// Things side by side, all as wide and as tall as each other.
class EvenRow extends StatelessWidget {
  const EvenRow({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.m,
          children: [for (final child in children) Expanded(child: child)],
        ),
      );
}

/// A big number over a small label.
class StatTile extends StatelessWidget {
  const StatTile({required this.value, required this.label, this.tone = Tone.info, this.filled = false, this.note, super.key});

  final String value;
  final String label;

  /// The color of the number, and of the whole tile when it is [filled].
  final Tone tone;
  final bool filled;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = tone.foreground(c);
    final small = context.text.bodySmall!;
    return AppCard(
      color: filled ? tone.background(c) : null,
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: Space.m),
      child: Column(
        children: [
          for (final (text, style) in [
            (value, context.text.headlineSmall!.copyWith(color: color)),
            (label, small.copyWith(color: filled ? color : c.onSurfaceVariant)),
            if (note != null) (note!, small.copyWith(color: filled ? color : c.danger)),
          ])
            // On one line, a little smaller when large text doesn't fit.
            FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, style: style)),
        ],
      ),
    );
  }
}
