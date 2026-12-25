import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';

abstract final class AgColors() {
  static const nightFill = Color(0xFF0B2E38);
  static Color get background =>
      EgBrightness.pick(const Color(0xFFF6F8F8), EgTokens.darkBgPage);
  static Color get surface =>
      EgBrightness.pick(const Color(0xFFEEF2F2), EgTokens.darkBgMuted);
  static Color get card =>
      EgBrightness.pick(const Color(0xFFFFFFFF), EgTokens.darkBgSurface);
  static const onAccent = Color(0xFFFFFFFF);
  static const accentFill = Color(0xFF1A6F84);
  static const accentDarkFill = Color(0xFF145A6B);
  static const errorFill = Color(0xFFB42318);
  static Color get inkFill =>
      EgBrightness.pick(const Color(0xFF14202A), const Color(0xFF334349));
  static Color get line =>
      EgBrightness.pick(const Color(0xFFE8EEEF), EgTokens.darkBorderDefault);
  static Color get control =>
      EgBrightness.pick(const Color(0xFFD3DCDE), EgTokens.darkBorderDefault);
  static Color get hairline =>
      EgBrightness.pick(const Color(0xFFDFE6E7), EgTokens.darkBorderDefault);
  static Color get menuLine =>
      EgBrightness.pick(const Color(0xFFE6ECED), EgTokens.darkBorderDefault);
  static Color get segment =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get text =>
      EgBrightness.pick(const Color(0xFF14202A), EgTokens.darkTextDefault);
  static Color get text2 =>
      EgBrightness.pick(const Color(0xFF334349), EgTokens.darkTextMuted);
  static Color get muted =>
      EgBrightness.pick(const Color(0xFF5F7176), EgTokens.darkTextSubtle);
  static Color get faint =>
      EgBrightness.pick(const Color(0xFF9AAAAE), EgTokens.darkTextSubtle);
  static Color get disabled =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
  static Color get accent =>
      EgBrightness.pick(const Color(0xFF1A6F84), EgTokens.darkActionOnSubtle);
  static Color get accentDark =>
      EgBrightness.pick(const Color(0xFF145A6B), EgTokens.darkActionOnSubtle);
  static Color get accentTint =>
      EgBrightness.pick(const Color(0xFFE3F1F5), EgTokens.darkActionSubtle);
  static Color get chipSelected =>
      EgBrightness.pick(const Color(0xFFEDF5F7), EgTokens.darkActionSubtle);
  static Color get thumbEnd =>
      EgBrightness.pick(const Color(0xFFDCE9ED), EgTokens.darkBorderDefault);
  static Color get error =>
      EgBrightness.pick(const Color(0xFFB42318), EgTokens.darkTextDanger);
  static Color get errorTint =>
      EgBrightness.pick(const Color(0xFFFEF3F2), EgTokens.darkDangerBg);
  static Color get success =>
      EgBrightness.pick(const Color(0xFF17B26A), EgTokens.darkSuccessBorder);
  static Color get successDark =>
      EgBrightness.pick(const Color(0xFF067647), EgTokens.darkSuccessBorder);
  static Color get successTint =>
      EgBrightness.pick(const Color(0xFFECFDF3), EgTokens.darkSuccessBg);
  static const warning = Color(0xFF7FB8C7);
  static Color get warningDark =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted);
  static Color get warningTint =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static const veil = Color(0x6614202A);
  static Color get sheetHandle =>
      EgBrightness.pick(const Color(0xFFC4CFD1), EgTokens.darkBorderToggle);
}

abstract final class AgText() {
  static TextStyle of(
    double size,
    double line, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? spacing,
    TextDecoration? decoration,
  }) => TextStyle(
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    color: color ?? AgColors.text,
    letterSpacing: spacing,
    decoration: decoration,
    decorationColor: color ?? AgColors.text,
  );

  static TextStyle get big =>
      of(26, 32, weight: FontWeight.w600, spacing: -.52);
  static TextStyle get title => of(16, 24, weight: FontWeight.w600);
  static TextStyle get sheetTitle => of(17, 24, weight: FontWeight.w600);
  static TextStyle get row => of(14, 20, weight: FontWeight.w600);
  static TextStyle get body => of(14, 20);
  static TextStyle get label =>
      of(13, 17, weight: FontWeight.w500, color: AgColors.text2);
  static TextStyle get small => of(12, 16, color: AgColors.muted);
  static TextStyle get tiny => of(11, 14, color: AgColors.muted);
  static TextStyle get link => of(
    14,
    20,
    weight: FontWeight.w600,
    color: AgColors.accentDark,
    decoration: TextDecoration.underline,
  );
  static TextStyle get linkSmall => of(
    12,
    20,
    weight: FontWeight.w600,
    color: AgColors.accentDark,
    decoration: TextDecoration.underline,
  );
  static TextStyle get section => of(13, 18, weight: FontWeight.w600);
}

abstract final class AgLayout() {
  static const gutter = 16.0;
  static const radius = 14.0;
  static const control = 40.0;
  static const sheetInset = 10.0;
}
