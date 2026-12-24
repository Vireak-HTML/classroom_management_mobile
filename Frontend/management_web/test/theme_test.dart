import 'package:flutter_test/flutter_test.dart';
import 'package:management_web/core/theme.dart';
import 'package:material_ui/material_ui.dart';

/// How well two colours can be told apart, from 1 to 21, as defined by WCAG.
double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
}

void main() {
  test('text can be read on every background it is used on', () {
    const backgrounds = [AppColors.surface, AppColors.background, AppColors.hover];
    for (final background in backgrounds) {
      for (final text in [
        AppColors.text,
        AppColors.muted,
        AppColors.primary,
        AppColors.danger,
        AppColors.success,
        AppColors.warning,
      ]) {
        expect(_contrast(text, background), greaterThanOrEqualTo(4.5), reason: '$text on $background');
      }
    }
    for (final tone in Tone.values) {
      expect(_contrast(tone.text, tone.background), greaterThanOrEqualTo(4.5), reason: '$tone');
    }
    expect(_contrast(AppColors.primary, AppColors.primarySoft), greaterThanOrEqualTo(4.5));
    expect(_contrast(Colors.white, AppColors.primary), greaterThanOrEqualTo(4.5));
    expect(_contrast(Colors.white, AppColors.danger), greaterThanOrEqualTo(4.5));
  });

  test('the edge of a field can be seen', () {
    expect(_contrast(AppColors.fieldBorder, AppColors.surface), greaterThanOrEqualTo(3));
  });
}
