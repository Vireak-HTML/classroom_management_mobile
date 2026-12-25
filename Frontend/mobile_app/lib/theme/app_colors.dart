import 'package:material_ui/material_ui.dart';

/// Color values taken from the ClassMaster Figma design tokens, with a dark set for the
/// Appearance setting. Read them with `context.colors` so they follow the current theme.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.primaryText,
    required this.primaryContainer,
    required this.surface,
    required this.card,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.border,
    required this.fieldBorder,
    required this.success,
    required this.successContainer,
    required this.warningAccent,
    required this.warning,
    required this.warningContainer,
    required this.danger,
    required this.dangerContainer,
    required this.track,
    required this.divider,
    required this.shadow,
  });

  static const light = AppColors(
    primary: Color(0xFF0050CB),
    primaryText: Color(0xFF0040A1),
    primaryContainer: Color(0xFFD3E4FE),
    surface: Color(0xFFF8F9FF),
    card: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0B1C30),
    onSurfaceVariant: Color(0xFF424656),
    border: Color(0xFFD0D6E2),
    fieldBorder: Color(0xFF7C8AA0),
    success: Color(0xFF007432),
    successContainer: Color(0xFFDCFCE7),
    warningAccent: Color(0xFFB45309),
    warning: Color(0xFF7F4F00),
    warningContainer: Color(0xFFFFE2B8),
    danger: Color(0xFFC62828),
    dangerContainer: Color(0xFFFDE8E8),
    track: Color(0xFFE5EEFC),
    divider: Color(0xFFEEF1F8),
    shadow: Color(0x0F0B1C30),
  );

  static const dark = AppColors(
    primary: Color(0xFF2F6FE4),
    primaryText: Color(0xFFA9C7FF),
    primaryContainer: Color(0xFF1D3358),
    surface: Color(0xFF0E1420),
    card: Color(0xFF182030),
    onSurface: Color(0xFFE8ECF5),
    onSurfaceVariant: Color(0xFFABB3C5),
    border: Color(0xFF3A4458),
    fieldBorder: Color(0xFF7A859C),
    success: Color(0xFF7FE3A0),
    successContainer: Color(0xFF123D25),
    warningAccent: Color(0xFFE39A4B),
    warning: Color(0xFFFFCF8F),
    warningContainer: Color(0xFF45300F),
    danger: Color(0xFFFF9A94),
    dangerContainer: Color(0xFF47201F),
    track: Color(0xFF2A3448),
    divider: Color(0xFF273043),
    shadow: Color(0x00000000),
  );

  final Color primary;

  /// Blue text and icons on a light blue or plain background.
  final Color primaryText;
  final Color primaryContainer;
  final Color surface;
  final Color card;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color border;

  /// Around something to type in or choose from: 3:1 against what is behind it, so it can be seen.
  final Color fieldBorder;
  final Color success;
  final Color successContainer;
  final Color warningAccent;
  final Color warning;
  final Color warningContainer;
  final Color danger;
  final Color dangerContainer;
  final Color track;
  final Color divider;
  final Color shadow;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : other ?? this;
}

extension AppThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;

  /// The text sizes of the app, listed in app_theme.dart.
  TextTheme get text => Theme.of(this).textTheme;
}
