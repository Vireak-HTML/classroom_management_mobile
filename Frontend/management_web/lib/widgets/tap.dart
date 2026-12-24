import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Something to press that is not a button, such as a table row or a card. It gives all of them
/// the same hover colour and the same ring when the keyboard is on them.
class AppTap extends StatefulWidget {
  final VoidCallback? onTap;
  final double radius;
  final Widget child;

  const AppTap({super.key, required this.onTap, this.radius = 8, required this.child});

  @override
  State<AppTap> createState() => _AppTapState();
}

class _AppTapState extends State<AppTap> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    final corners = BorderRadius.circular(widget.radius);
    return InkWell(
      onTap: widget.onTap,
      onFocusChange: (focused) => setState(() => _focused = focused),
      focusColor: Colors.transparent,
      borderRadius: corners,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: corners,
          border: _focused ? const Border.fromBorderSide(kFocusRing) : null,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Text that opens another page.
class AppLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const AppLink(this.label, {super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) => Semantics(
        link: true,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            overlayColor: Colors.transparent,
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 32),
          ).copyWith(
            // Underlined below the mouse, like links on other websites.
            textStyle: WidgetStateProperty.resolveWith(
              (states) => AppText.label.copyWith(
                fontSize: 14,
                fontFamily: 'Roboto',
                decoration: states.contains(WidgetState.hovered) ? TextDecoration.underline : null,
              ),
            ),
          ),
          child: Text(label),
        ),
      );
}
