import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Distances between things, in steps of 4.
abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
}

/// How round corners are: small things, cards, and panels.
abstract final class Corner {
  static const s = 12.0;
  static const m = 16.0;
  static const l = 24.0;
}

/// Phones use the full width. Tablets get a centered column.
const maxPageWidth = 600.0;

abstract final class AppTheme {
  static final ThemeData light = _build(AppColors.light, Brightness.light);
  static final ThemeData dark = _build(AppColors.dark, Brightness.dark);

  /// Every text in the app has one of these sizes.
  static TextTheme _text(AppColors c) {
    TextStyle style(double size, FontWeight weight, double height, [Color? color]) => TextStyle(
          fontFamily: 'Roboto',
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: 0,
          color: color ?? c.onSurface,
        );
    return TextTheme(
      displaySmall: style(36, FontWeight.w600, 1.15), // the one number a page is about
      headlineMedium: style(28, FontWeight.w600, 1.2), // before signing in
      headlineSmall: style(24, FontWeight.w600, 1.25), // the title of a tab, and statistics
      titleLarge: style(20, FontWeight.w600, 1.3), // the title of a page, a person or a class
      titleMedium: style(16, FontWeight.w600, 1.35), // the title of a section or card
      titleSmall: style(16, FontWeight.w500, 1.35), // the title of a row
      bodyLarge: style(16, FontWeight.w400, 1.45), // reading and typing
      bodyMedium: style(14, FontWeight.w400, 1.4), // details
      bodySmall: style(12, FontWeight.w400, 1.35),
      labelLarge: style(14, FontWeight.w600, 1.25), // buttons and links
      labelMedium: style(12, FontWeight.w500, 1.3), // pills and tabs
      labelSmall: style(11, FontWeight.w600, 1.2), // inside small squares
    );
  }

  static ThemeData _build(AppColors c, Brightness brightness) {
    final text = _text(c);
    OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(Corner.s),
          borderSide: BorderSide(color: color, width: width),
        );
    final hint = text.bodyLarge!.copyWith(color: c.onSurfaceVariant);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: c.surface,
      fontFamily: 'Roboto',
      extensions: [c],
      textTheme: text,
      colorScheme: ColorScheme.fromSeed(
        seedColor: c.primary,
        brightness: brightness,
        primary: c.primary,
        onPrimary: Colors.white,
        surface: c.card,
        onSurface: c.onSurface,
        onSurfaceVariant: c.onSurfaceVariant,
        outline: c.fieldBorder,
        outlineVariant: c.border,
        error: c.danger,
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: c.surface,
        foregroundColor: c.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.primaryContainer,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(size: 24, color: states.contains(WidgetState.selected) ? c.primaryText : c.onSurfaceVariant),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? text.labelMedium!.copyWith(fontWeight: FontWeight.w600, color: c.primaryText)
              : text.labelMedium!.copyWith(color: c.onSurfaceVariant),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
        extendedTextStyle: text.labelLarge,
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: c.primaryText)),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primaryText,
          padding: const EdgeInsets.symmetric(horizontal: Space.s),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primaryText,
          side: BorderSide(color: c.primaryText),
          textStyle: text.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.card,
        selectedColor: c.primary,
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(color: states.contains(WidgetState.selected) ? c.primary : c.fieldBorder),
        ),
        shape: const StadiumBorder(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: Space.s),
        labelStyle: text.labelMedium!.copyWith(fontSize: 13, color: c.onSurface),
        secondaryLabelStyle: text.labelMedium!.copyWith(fontSize: 13, color: Colors.white),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.card,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: 14),
        hintStyle: hint,
        hintMaxLines: 1,
        errorStyle: text.bodyMedium!.copyWith(color: c.danger),
        errorMaxLines: 3,
        enabledBorder: field(c.fieldBorder),
        disabledBorder: field(c.border),
        focusedBorder: field(c.primary, 2),
        errorBorder: field(c.danger),
        focusedErrorBorder: field(c.danger, 2),
      ),
      searchBarTheme: SearchBarThemeData(
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStatePropertyAll(c.card),
        side: WidgetStatePropertyAll(BorderSide(color: c.fieldBorder)),
        constraints: const BoxConstraints(minHeight: 52),
        padding: const WidgetStatePropertyAll(EdgeInsets.only(left: Space.l, right: Space.xs)),
        textStyle: WidgetStatePropertyAll(text.bodyLarge),
        hintStyle: WidgetStatePropertyAll(hint),
      ),
      listTileTheme: ListTileThemeData(titleTextStyle: text.bodyLarge, iconColor: c.primaryText),
      dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(linearTrackColor: c.track),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(maxWidth: maxPageWidth),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Corner.l))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.l)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium!.copyWith(color: c.onSurfaceVariant),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

/// Pages stop at their ends. Android would otherwise stretch the cards and text there.
class SteadyScrolling extends MaterialScrollBehavior {
  const SteadyScrolling();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}
