import 'package:material_ui/material_ui.dart';

import '../services/data.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'form.dart';
import 'labels.dart';

class RowTile extends StatelessWidget {
  const RowTile({
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.titleColor,
    this.leading,
    this.trailing,
    this.end,
    this.value,
    this.onTap,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Color? titleColor;
  final Widget? leading;

  /// An icon in the place of the arrow that a row has when it can be tapped.
  final Widget? trailing;

  /// Like [trailing] for something wider, such as a pill or a button. Goes below the text when the
  /// person uses large text, so there is room for whole words.
  final Widget? end;

  /// Small text before the arrow, such as "3 new".
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plain = subtitle == null && leading == null;
    final below = end != null && MediaQuery.textScalerOf(context).scale(1) > 1.3;
    // One item per row for screen readers, also when a row can't be tapped.
    return Semantics(
      container: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
            child: Row(
              spacing: Space.m,
              children: [
                ?leading,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: (plain ? context.text.bodyLarge : context.text.titleSmall)!.copyWith(color: titleColor),
                      ),
                      if (textOr(subtitle).isNotEmpty) Note(subtitle!, color: subtitleColor),
                      if (below) Padding(padding: const EdgeInsets.only(top: Space.s), child: end),
                    ],
                  ),
                ),
                if (value != null)
                  // Only as wide as it needs, so the title and its details keep the rest.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 150),
                    child: Text(
                      value!,
                      textAlign: TextAlign.end,
                      style: context.text.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                    ),
                  ),
                if (end != null && !below) end!,
                if (trailing != null)
                  trailing!
                else if (onTap != null && end == null)
                  Icon(Icons.chevron_right, size: 20, color: c.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A setting that is on or off.
class SwitchRow extends StatelessWidget {
  const SwitchRow({required this.title, required this.value, required this.onChanged, super.key});

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
        value: value,
        onChanged: onChanged == null
            ? null
            : (on) {
                onChanged!(on);
                AppForm.changed(context);
              },
        activeTrackColor: context.colors.primary,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.l),
        title: Text(title),
      );
}

/// A small colored square at the start of a row, such as a date or the type of a file.
class SquareBadge extends StatelessWidget {
  const SquareBadge({required this.child, this.tone = Tone.info, super.key});

  final Widget child;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: tone.background(context.colors), borderRadius: BorderRadius.circular(Corner.s)),
        child: IconTheme(
          data: IconThemeData(size: 22, color: tone.foreground(context.colors)),
          child: DefaultTextStyle(
            style: context.text.labelSmall!.copyWith(color: tone.foreground(context.colors)),
            textAlign: TextAlign.center,
            child: MediaQuery.withNoTextScaling(child: child),
          ),
        ),
      );
}

/// "Aug 16".
class DateBadge extends StatelessWidget {
  const DateBadge(this.date, {super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context) => SquareBadge(
        child: Text.rich(
          TextSpan(
            text: '${months[date.month - 1]}\n',
            children: [TextSpan(text: '${date.day}', style: const TextStyle(fontSize: 16))],
          ),
        ),
      );
}
