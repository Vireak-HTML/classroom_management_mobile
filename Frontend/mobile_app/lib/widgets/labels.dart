import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// The heading of a part of a page.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {this.subtitle, this.action, super.key});

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
        spacing: Space.s,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: Space.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text(title, style: context.text.titleMedium)),
                  if (subtitle != null) Note(subtitle!),
                ],
              ),
            ),
          ),
          ?action,
        ],
      );
}

/// Smaller, quieter text: details and explanations.
class Note extends StatelessWidget {
  const Note(this.text, {this.center = false, this.color, this.maxLines, super.key});

  final String text;
  final bool center;
  final Color? color;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: center ? TextAlign.center : null,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: context.text.bodyMedium!.copyWith(color: color ?? context.colors.onSurfaceVariant),
      );
}

enum Tone {
  info,
  success,
  warning,
  danger,
  neutral;

  Color background(AppColors c) => switch (this) {
        info => c.primaryContainer,
        success => c.successContainer,
        warning => c.warningContainer,
        danger => c.dangerContainer,
        neutral => c.track,
      };

  Color foreground(AppColors c) => switch (this) {
        info => c.primaryText,
        success => c.success,
        warning => c.warning,
        danger => c.danger,
        neutral => c.onSurfaceVariant,
      };
}

/// A word or two about the state of something.
class Pill extends StatelessWidget {
  const Pill(this.text, {this.tone = Tone.info, super.key});

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: Space.xs),
        decoration: BoxDecoration(color: tone.background(context.colors), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: context.text.labelMedium!.copyWith(color: tone.foreground(context.colors))),
      );
}

/// Something to know before going on, or the reason something didn't work. Read out when it appears.
class Notice extends StatelessWidget {
  const Notice(this.message, {this.tone = Tone.warning, super.key});

  final String message;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final color = tone.foreground(context.colors);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(Space.m),
        decoration: BoxDecoration(color: tone.background(context.colors), borderRadius: BorderRadius.circular(Corner.s)),
        child: Row(
          spacing: Space.s,
          children: [
            Icon(tone == Tone.danger ? Icons.error_outline : Icons.info_outline, size: 20, color: color),
            Expanded(child: Note(message, color: color)),
          ],
        ),
      ),
    );
  }
}
