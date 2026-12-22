import 'package:material_ui/material_ui.dart';

import '../services/api.dart';
import '../services/data.dart';
import '../theme/app_colors.dart';

export '../theme/app_colors.dart';

/// Phones use the full width. Tablets get a centered column.
const _maxWidth = 480.0;

// ── Page ─────────────────────────────────────────────────────────────────────

/// One screen: a header, scrolling content and an optional button area that stays visible.
class AppPage extends StatelessWidget {
  const AppPage({
    required this.title,
    required this.children,
    this.logo,
    this.trailing,
    this.bottom,
    this.fab,
    this.onRefresh,
    super.key,
  });

  final String title;
  final List<Widget> children;

  /// The icon shown in the blue box on a tab screen. Without it the page has a back button.
  final IconData? logo;
  final Widget? trailing;
  final Widget? bottom;
  final Widget? fab;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    // Not a lazy list: a form keeps what was typed or uploaded when it scrolls out of view.
    final list = SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, 8, 20, fab == null ? 24 : 96),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: children),
    );
    return Scaffold(
      floatingActionButton: fab,
      bottomNavigationBar: bottom == null ? null : BottomArea(child: bottom!),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    children: [
                      logo == null ? const AppBackButton() : LogoBox(icon: logo!),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                              color: context.colors.onSurface,
                            ),
                          ),
                        ),
                      ),
                      trailing ?? const SelfAvatar(),
                    ],
                  ),
                ),
                Expanded(child: onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, child: list)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stays at the bottom, above the keyboard. Messages appear above it instead of over it.
class BottomArea extends StatelessWidget {
  const BottomArea({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: child,
            ),
          ),
        ),
      );
}

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key});

  @override
  Widget build(BuildContext context) => CircleButton(
        icon: Icons.chevron_left,
        tooltip: 'Back',
        onPressed: () => Navigator.of(context).maybePop(),
      );
}

class CircleButton extends StatelessWidget {
  const CircleButton({required this.icon, required this.tooltip, required this.onPressed, super.key});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 40,
        child: IconButton(
          onPressed: onPressed,
          tooltip: tooltip,
          icon: Icon(icon, size: 22),
          style: IconButton.styleFrom(
            backgroundColor: context.colors.card,
            foregroundColor: context.colors.onSurface,
            padding: EdgeInsets.zero,
          ),
        ),
      );
}

class LogoBox extends StatelessWidget {
  const LogoBox({this.icon = Icons.school_outlined, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: context.colors.primary, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: Colors.white, size: 24),
      );
}

/// The round "+" button of a list.
class AppFab extends StatelessWidget {
  const AppFab({required this.tooltip, required this.onPressed, this.icon = Icons.add, super.key});

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) => FloatingActionButton(
        heroTag: null,
        onPressed: onPressed,
        tooltip: tooltip,
        shape: const CircleBorder(),
        backgroundColor: context.colors.primary,
        foregroundColor: Colors.white,
        child: Icon(icon, size: 26),
      );
}

// ── People ───────────────────────────────────────────────────────────────────

class Avatar extends StatelessWidget {
  const Avatar({required this.name, this.url, this.size = 40, super.key});

  final Object? name;
  final Object? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final letters = Center(
      child: Text(
        initials(name),
        textScaler: TextScaler.noScaling,
        style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w600, color: c.primaryText),
      ),
    );
    final photo = textOr(url);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: c.primaryContainer, shape: BoxShape.circle),
        child: photo.isEmpty
            ? letters
            : Image.network(
                photo,
                fit: BoxFit.cover,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (_, _, _) => letters,
              ),
      ),
    );
  }
}

/// The signed-in person, in the corner of most pages.
class SelfAvatar extends StatelessWidget {
  const SelfAvatar({this.size = 40, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Api.instance,
        builder: (_, _) => Avatar(name: Api.instance.user?['name'], url: Api.instance.user?['avatar_url'], size: size),
      );
}

// ── Cards and rows ───────────────────────────────────────────────────────────

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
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
    final radius = BorderRadius.circular(16);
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
            for (final (i, child) in children.indexed) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: context.colors.divider),
              child,
            ],
          ],
        ),
      );
}

class RowTile extends StatelessWidget {
  const RowTile({
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.titleColor,
    this.leading,
    this.trailing,
    this.value,
    this.chevron = true,
    this.onTap,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Color? titleColor;
  final Widget? leading;
  final Widget? trailing;

  /// Small text before the arrow, such as "3 new".
  final String? value;
  final bool chevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // One item per row for screen readers, also when a row can't be tapped.
    return Semantics(
      container: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: subtitle == null && leading == null ? FontWeight.w400 : FontWeight.w500,
                          color: titleColor ?? c.onSurface,
                        ),
                      ),
                      if (textOr(subtitle).isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(subtitle!, style: TextStyle(fontSize: 13, color: subtitleColor ?? c.onSurfaceVariant)),
                      ],
                    ],
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: 12),
                  // Only as wide as it needs, so the title and its details keep the rest.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 150),
                    child: Text(
                      value!,
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 13, color: c.onSurfaceVariant),
                    ),
                  ),
                ],
                if (trailing != null) ...[const SizedBox(width: 12), trailing!],
                if (onTap != null && chevron && trailing == null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, size: 18, color: c.onSurfaceVariant),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({required this.title, required this.value, required this.onChanged, super.key});

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => CheckboxListTile(
        value: value,
        onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
        activeColor: context.colors.primary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        title: Text(title, style: TextStyle(fontSize: 15, color: context.colors.onSurface)),
      );
}

/// The blue card at the top of a class.
class HeroCard extends StatelessWidget {
  const HeroCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0050CB), Color(0xFF0040A1)],
          ),
        ),
        child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child),
      );
}

/// Every card in a row as tall as the tallest one.
class EvenRow extends StatelessWidget {
  const EvenRow({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: child),
            ],
          ],
        ),
      );
}

// ── Text ─────────────────────────────────────────────────────────────────────

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {this.action, super.key});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          ?action,
        ],
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {this.subtitle, this.action, super.key});

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w500, color: c.onSurface)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
              ],
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

class Note extends StatelessWidget {
  const Note(this.text, {this.center = false, super.key});

  final String text;
  final bool center;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: center ? TextAlign.center : null,
        style: TextStyle(fontSize: 13, height: 1.4, color: context.colors.onSurfaceVariant),
      );
}

enum Tone { info, success, warning, danger, neutral }

extension ToneColors on Tone {
  Color background(AppColors c) => switch (this) {
        Tone.info => c.primaryContainer,
        Tone.success => c.successContainer,
        Tone.warning => c.warningContainer,
        Tone.danger => c.dangerContainer,
        Tone.neutral => c.track,
      };

  Color foreground(AppColors c) => switch (this) {
        Tone.info => c.primaryText,
        Tone.success => c.success,
        Tone.warning => c.warning,
        Tone.danger => c.danger,
        Tone.neutral => c.onSurfaceVariant,
      };
}

class Pill extends StatelessWidget {
  const Pill(this.text, {this.tone = Tone.info, super.key});

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: tone.background(context.colors), borderRadius: BorderRadius.circular(20)),
        child: Text(
          text,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: tone.foreground(context.colors)),
        ),
      );
}

/// A big number over a small label. Without a tone it is a white card with blue figures.
class StatTile extends StatelessWidget {
  const StatTile({required this.value, required this.label, this.tone, this.valueColor, this.note, super.key});

  final String value;
  final String label;
  final Tone? tone;
  final Color? valueColor;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = tone?.foreground(c);
    return AppCard(
      color: tone?.background(c),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500, color: color ?? valueColor ?? c.primaryText),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: color ?? c.onSurfaceVariant),
          ),
          if (note != null) Text(note!, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: color ?? c.danger)),
        ],
      ),
    );
  }
}

/// A round or square icon on a light background.
class IconBox extends StatelessWidget {
  const IconBox(this.icon, {this.tone = Tone.info, super.key});

  final IconData icon;
  final Tone tone;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: 19,
        backgroundColor: tone.background(context.colors),
        child: Icon(icon, size: 19, color: tone.foreground(context.colors)),
      );
}

// ── Controls ─────────────────────────────────────────────────────────────────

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
    final foreground = secondary ? c.primaryText : Colors.white;
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: compact ? const Size(64, 40) : const Size.fromHeight(52),
        padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 12, vertical: 8),
        backgroundColor: danger ? const Color(0xFFC62828) : (secondary ? c.primaryContainer : c.primary),
        foregroundColor: foreground,
        disabledBackgroundColor: c.track,
        disabledForegroundColor: c.onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(compact ? 12 : 14)),
        textStyle: TextStyle(fontSize: compact ? 14 : 15, fontWeight: FontWeight.w600, fontFamily: 'Roboto'),
      ),
      child: busy
          ? SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: c.primaryText))
          : Text(label, textAlign: TextAlign.center),
    );
  }
}

class LinkButton extends StatelessWidget {
  const LinkButton(this.label, {required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: context.colors.primaryText,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          minimumSize: const Size(40, 40),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, fontFamily: 'Roboto'),
        ),
        child: Text(label),
      );
}

InputDecoration _boxDecoration(BuildContext context, {String? hint, double radius = 12, Widget? suffix, Widget? prefix}) {
  final c = context.colors;
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: BorderSide(color: color, width: width));
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(fontSize: 15, color: c.onSurfaceVariant.withValues(alpha: 0.8)),
    filled: true,
    fillColor: c.card,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    enabledBorder: border(c.border),
    disabledBorder: border(c.divider),
    focusedBorder: border(c.primary, 1.5),
    suffixIcon: suffix,
    prefixIcon: prefix,
  );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {required this.child, super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.colors.onSurface)),
          const SizedBox(height: 8),
          child,
        ],
      );
}

class AppField extends StatefulWidget {
  const AppField({
    required this.controller,
    this.label,
    this.hint,
    this.password = false,
    this.lines = 1,
    this.keyboard,
    this.capitals = TextCapitalization.none,
    this.autofill,
    this.enabled = true,
    this.maxLength,
    this.action,
    this.onSubmitted,
    this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final bool password;
  final int lines;
  final TextInputType? keyboard;
  final TextCapitalization capitals;
  final String? autofill;
  final bool enabled;
  final int? maxLength;
  final TextInputAction? action;
  final VoidCallback? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: widget.controller,
      obscureText: widget.password && _hidden,
      autocorrect: !widget.password && widget.keyboard != TextInputType.emailAddress,
      enableSuggestions: !widget.password,
      minLines: widget.lines,
      maxLines: widget.password ? 1 : (widget.lines == 1 ? 1 : widget.lines + 4),
      maxLength: widget.maxLength,
      buildCounter: (_, {required currentLength, required isFocused, required maxLength}) => null,
      keyboardType: widget.keyboard ?? (widget.lines > 1 ? TextInputType.multiline : null),
      textCapitalization: widget.capitals,
      autofillHints: widget.autofill == null ? null : [widget.autofill!],
      enabled: widget.enabled,
      textInputAction: widget.action ?? (widget.lines > 1 ? null : TextInputAction.next),
      onSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
      onChanged: widget.onChanged,
      style: TextStyle(fontSize: 15, color: context.colors.onSurface),
      decoration: _boxDecoration(
        context,
        hint: widget.hint,
        suffix: widget.password
            ? LinkButton(_hidden ? 'Show' : 'Hide', onPressed: () => setState(() => _hidden = !_hidden))
            : null,
      ),
    );
    return widget.label == null ? field : FieldLabel(widget.label!, child: field);
  }
}

class SearchField extends StatelessWidget {
  const SearchField({required this.hint, required this.onChanged, super.key});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: 15, color: context.colors.onSurface),
        decoration: _boxDecoration(
          context,
          hint: hint,
          radius: 26,
          prefix: Icon(Icons.search, size: 20, color: context.colors.onSurfaceVariant),
        ),
      );
}

/// Looks like a text field and opens a picker.
class PickerField extends StatelessWidget {
  const PickerField({required this.label, required this.value, required this.onTap, this.hint = '', this.onClear, super.key});

  final String label;
  final String? value;
  final String hint;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FieldLabel(
      label,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: _boxDecoration(
              context,
              suffix: onClear != null && value != null
                  ? IconButton(onPressed: onClear, tooltip: 'Clear', icon: const Icon(Icons.close, size: 18))
                  : Icon(Icons.expand_more, size: 20, color: c.onSurfaceVariant),
            ),
            child: Text(
              value ?? hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15, color: value == null ? c.onSurfaceVariant : c.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of choices, such as "All 24", "To grade 11".
class FilterPills<T> extends StatelessWidget {
  const FilterPills({required this.options, required this.value, required this.onChanged, super.key});

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (i, option) in options.entries.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              ChoicePill(option.value, selected: option.key == value, onTap: () => onChanged(option.key)),
            ],
          ],
        ),
      );
}

class ChoicePill extends StatelessWidget {
  const ChoicePill(this.label, {required this.selected, required this.onTap, super.key});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.primary : c.card,
        shape: StadiumBorder(side: BorderSide(color: selected ? c.primary : c.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36, minWidth: 48),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: selected ? Colors.white : c.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

// ── States ───────────────────────────────────────────────────────────────────

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.message, {this.title, this.icon = Icons.inbox_outlined, this.action, super.key});

  final String message;
  final String? title;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: context.colors.primaryContainer,
              child: Icon(icon, size: 28, color: context.colors.primaryText),
            ),
            const SizedBox(height: 16),
            if (title != null) ...[
              Text(
                title!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: context.colors.onSurface),
              ),
              const SizedBox(height: 6),
            ],
            Note(message, center: true),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      );
}

// ── Messages, questions and sheets ───────────────────────────────────────────

void showMessage(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Asks before something that can't be undone.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  String cancel = 'Cancel',
  bool danger = true,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
        content: Text(message, style: TextStyle(fontSize: 14, height: 1.4, color: context.colors.onSurfaceVariant)),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(child: AppButton(cancel, secondary: true, onPressed: () => Navigator.pop(context, false))),
              const SizedBox(width: 10),
              Expanded(child: AppButton(action, danger: danger, onPressed: () => Navigator.pop(context, true))),
            ],
          ),
        ],
      ),
    ) ??
    false;

/// A panel from the bottom that stays above the keyboard.
Future<T?> showSheet<T>(BuildContext context, {required String title, required WidgetBuilder builder}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: context.colors.onSurface)),
                const SizedBox(height: 16),
                builder(context),
              ],
            ),
          ),
        ),
      ),
    );

/// Lets the person pick one of [options], and returns its key.
Future<T?> choose<T>(BuildContext context, {required String title, required Map<T, String> options, T? selected}) =>
    showSheet<T>(
      context,
      title: title,
      builder: (context) => Column(
        children: [
          for (final option in options.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(option.value, style: TextStyle(fontSize: 15, color: context.colors.onSurface)),
              trailing: option.key == selected ? Icon(Icons.check, color: context.colors.primaryText) : null,
              onTap: () => Navigator.pop(context, option.key),
            ),
        ],
      ),
    );

// ── Class colors ─────────────────────────────────────────────────────────────

const classColors = ['#0050CB', '#007432', '#B45309', '#7C3AED', '#C62828'];

Color classColor(Object? hex) {
  final value = int.tryParse(textOr(hex).replaceFirst('#', ''), radix: 16);
  return Color(value == null ? 0xFF0050CB : 0xFF000000 | value);
}
