import 'package:material_ui/material_ui.dart';

/// The colours of the portal. Text reaches a contrast of 4.5 to 1 on every background it is used
/// on, and the borders of fields reach 3 to 1 (WCAG 2.1 AA).
abstract final class AppColors {
  static const background = Color(0xFFF6F8FC);
  static const surface = Colors.white;
  static const primary = Color(0xFF0052CC);
  static const primarySoft = Color(0xFFE8F0FE);
  static const text = Color(0xFF0F172A);
  static const muted = Color(0xFF556274);
  static const border = Color(0xFFE2E8F0);
  static const fieldBorder = Color(0xFF7C8AA0);
  static const divider = Color(0xFFEDF1F7);
  static const hover = Color(0xFFF3F6FB);
  static const danger = Color(0xFFB91C1C);
  static const success = Color(0xFF166534);
  static const warning = Color(0xFF9A4A08);
}

/// What a pill or a message is about.
enum Tone {
  info(AppColors.primary, Color(0xFFDFEAFF)),
  success(AppColors.success, Color(0xFFDCFCE7)),
  warning(Color(0xFF854D0E), Color(0xFFFEF3C7)),
  danger(Color(0xFF991B1B), Color(0xFFFEE2E2));

  final Color text;
  final Color background;

  const Tone(this.text, this.background);
}

abstract final class AppText {
  static const pageTitle = TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w700, color: AppColors.text);
  static const heading = TextStyle(fontSize: 17, height: 1.3, fontWeight: FontWeight.w700, color: AppColors.text);
  static const figure = TextStyle(fontSize: 28, height: 1.2, fontWeight: FontWeight.w700, color: AppColors.text);
  static const body = TextStyle(fontSize: 14, height: 1.45, color: AppColors.text);
  static const strong = TextStyle(fontSize: 14, height: 1.45, fontWeight: FontWeight.w500, color: AppColors.text);
  static const muted = TextStyle(fontSize: 13, height: 1.45, color: AppColors.muted);
  static const label = TextStyle(fontSize: 13, height: 1.4, fontWeight: FontWeight.w500, color: AppColors.text);
}

/// Widths at which the layout changes, and the sizes of its fixed parts.
abstract final class AppLayout {
  /// Below this the menu hides behind a button, like on a phone.
  static const compact = 768.0;

  /// From here on the menu opens with its labels.
  static const wide = 1200.0;
  static const menu = 240.0;
  static const menuCollapsed = 72.0;
  static const topBar = 64.0;
  static const content = 1240.0;
  static const form = 720.0;
  static const gap = 18.0;
}

/// Short and only where it helps to follow a change. Off for people who ask their system for less motion.
abstract final class AppMotion {
  static const _duration = Duration(milliseconds: 180);
  static const curve = Curves.easeOut;

  static Duration of(BuildContext context) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : _duration;
}

/// The ring around whatever the keyboard is on.
const kFocusRing = BorderSide(color: AppColors.text, width: 2);

ThemeData buildTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    error: AppColors.danger,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
  );
  final corners = BorderRadius.circular(8);
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(borderRadius: corners, borderSide: BorderSide(color: color, width: width));
  final button = ButtonStyle(
    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: corners)),
    textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 14, fontWeight: FontWeight.w500, fontFamily: 'Roboto')),
    // Drawn outside the button with a small gap, so it also shows on a blue or red one.
    side: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.focused) ? kFocusRing.copyWith(strokeAlign: 3) : null,
    ),
  );

  return ThemeData(
    colorScheme: colors,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: NoSplash.splashFactory,
    hoverColor: AppColors.hover,
    dividerTheme: const DividerThemeData(color: AppColors.divider, space: 1, thickness: 1),
    filledButtonTheme: FilledButtonThemeData(style: button),
    textButtonTheme: TextButtonThemeData(style: button),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused) ? kFocusRing : null,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      hintStyle: AppText.body.copyWith(color: AppColors.muted),
      errorStyle: AppText.muted.copyWith(color: AppColors.danger),
      errorMaxLines: 3,
      enabledBorder: field(AppColors.fieldBorder),
      disabledBorder: field(AppColors.border),
      focusedBorder: field(AppColors.primary, 2),
      errorBorder: field(AppColors.danger),
      focusedErrorBorder: field(AppColors.danger, 2),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      labelStyle: AppText.label.copyWith(
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : AppColors.text,
        ),
      ),
      checkmarkColor: Colors.white,
      side: WidgetStateBorderSide.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? kFocusRing.copyWith(strokeAlign: 3)
            : BorderSide(color: states.contains(WidgetState.selected) ? AppColors.primary : AppColors.fieldBorder),
      ),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.text.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    // Floating, so a message never covers the menu.
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 400)),
  );
}
