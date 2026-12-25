import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'form.dart';
import 'labels.dart';

/// Choices next to each other, with one or several of them selected.
class ChoicePills<T> extends StatelessWidget {
  const ChoicePills({required this.options, required this.selected, required this.onTap, this.oneLine = false, super.key});

  final Map<T, String> options;
  final Set<T> selected;
  final ValueChanged<T>? onTap;

  /// Scrolls sideways instead of going on below.
  final bool oneLine;

  @override
  Widget build(BuildContext context) {
    final pills = [
      for (final option in options.entries)
        ChoiceChip(
          label: Text(option.value),
          selected: selected.contains(option.key),
          onSelected: onTap == null
              ? null
              : (_) {
                  onTap!(option.key);
                  AppForm.changed(context);
                },
        ),
    ];
    if (!oneLine) return Wrap(spacing: Space.s, children: pills);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none, // up to the edge of the screen, which shows that there is more
      child: Row(spacing: Space.s, children: pills),
    );
  }
}

/// Shows a part of a list, such as "All 24", "To grade 11".
class FilterPills<T> extends StatelessWidget {
  const FilterPills({required this.options, required this.value, required this.onChanged, super.key});

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) =>
      ChoicePills<T>(options: options, selected: {value}, onTap: onChanged, oneLine: true);
}

/// One of a few answers per row, each a single letter: small enough to fit beside a name.
class LetterChoice<T> extends StatelessWidget {
  const LetterChoice({required this.about, required this.options, required this.value, required this.onChanged, super.key});

  /// What the answer is about, for screen readers.
  final String about;
  final Map<T, (String, Tone)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final MapEntry(key: option, value: (label, tone)) in options.entries)
          Semantics(
            button: true,
            inMutuallyExclusiveGroup: true,
            checked: option == value,
            label: '$about: $label',
            excludeSemantics: true,
            onTap: () => onChanged(option),
            child: Tooltip(
              message: label,
              child: InkResponse(
                onTap: () => onChanged(option),
                radius: 24,
                child: SizedBox(
                  width: 42,
                  height: 48,
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: option == value ? tone.background(c) : null,
                        border: Border.all(
                          color: option == value ? tone.foreground(c) : c.border,
                          width: option == value ? 2 : 1,
                        ),
                      ),
                      child: Text(
                        label[0],
                        textScaler: TextScaler.noScaling,
                        style: context.text.labelLarge!.copyWith(
                          color: option == value ? tone.foreground(c) : c.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
