import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';

abstract final class AuthColors() {
  static Color get card =>
      EgBrightness.pick(const Color(0xFFFFFFFF), EgTokens.darkBgSurface);
  static const onAccent = Color(0xFFFFFFFF);
  static const accentFill = Color(0xFF1A6F84);
  static const accentDarkFill = Color(0xFF145A6B);
  static const errorFill = Color(0xFFB42318);
  static Color get inkFill =>
      EgBrightness.pick(const Color(0xFF14202A), const Color(0xFF334349));
  static Color get background =>
      EgBrightness.pick(const Color(0xFFF6F8F8), EgTokens.darkBgPage);
  static Color get surface =>
      EgBrightness.pick(const Color(0xFFEEF2F2), EgTokens.darkBgMuted);
  static Color get line =>
      EgBrightness.pick(const Color(0xFFE8EEEF), EgTokens.darkBorderDefault);
  static Color get rule =>
      EgBrightness.pick(const Color(0xFFD9E1E3), EgTokens.darkBorderDefault);
  static Color get control =>
      EgBrightness.pick(const Color(0xFFD3DCDE), EgTokens.darkBorderDefault);
  static Color get text =>
      EgBrightness.pick(const Color(0xFF14202A), EgTokens.darkTextDefault);
  static Color get text2 =>
      EgBrightness.pick(const Color(0xFF334349), EgTokens.darkTextMuted);
  static Color get muted =>
      EgBrightness.pick(const Color(0xFF5F7176), EgTokens.darkTextSubtle);
  static Color get placeholder =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
  static Color get accent =>
      EgBrightness.pick(const Color(0xFF1A6F84), EgTokens.darkActionOnSubtle);
  static Color get accentDark =>
      EgBrightness.pick(const Color(0xFF145A6B), EgTokens.darkActionOnSubtle);
  static Color get accentTint =>
      EgBrightness.pick(const Color(0xFFE3F1F5), EgTokens.darkActionSubtle);
  static Color get accentFaint =>
      EgBrightness.pick(const Color(0xFFF1F9FB), EgTokens.darkActionSubtle);
  static Color get accentBorder =>
      EgBrightness.pick(const Color(0xFFDCE9ED), EgTokens.darkBorderDefault);
  static Color get infoBorder =>
      EgBrightness.pick(const Color(0xFFCFE0E5), EgTokens.darkBorderDefault);
  static Color get warnBackground =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get warnBorder =>
      EgBrightness.pick(const Color(0xFFBFD8DF), EgTokens.darkBorderToggle);
  static Color get warnText =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted);
  static Color get error =>
      EgBrightness.pick(const Color(0xFFB42318), EgTokens.darkTextDanger);
  static Color get errorTint =>
      EgBrightness.pick(const Color(0xFFFEF3F2), EgTokens.darkDangerBg);
  static const heroBase = Color(0xFF0B2E38);
  static const scrim = Color(0x6614202A);
}

abstract final class AuthIcons() {
  static const back = IconData(0xf3cf, fontFamily: 'AuthIcons');
  static const mail = IconData(0xf422, fontFamily: 'AuthIcons');
  static const lock = IconData(0xf4c8, fontFamily: 'AuthIcons');
  static const eye = IconData(0xf424, fontFamily: 'AuthIcons');
  static const eyeOff = IconData(0xf662, fontFamily: 'AuthIcons');
  static const arrow = IconData(0xf50a, fontFamily: 'AuthIcons');
  static const flag = IconData(0xf42c, fontFamily: 'AuthIcons');
  static const globe = IconData(0xf68d, fontFamily: 'AuthIcons');
  static const person = IconData(0xf47d, fontFamily: 'AuthIcons');
  static const house = IconData(0xf447, fontFamily: 'AuthIcons');
  static const building = IconData(0xf8b5, fontFamily: 'AuthIcons');
  static const plane = IconData(0xf4d4, fontFamily: 'AuthIcons');
  static const info = IconData(0xf44c, fontFamily: 'AuthIcons');
  static const warning = IconData(0xf660, fontFamily: 'AuthIcons');
  static const alert = IconData(0xf658, fontFamily: 'AuthIcons');
  static const checkCircle = IconData(0xf3ff, fontFamily: 'AuthIcons');
  static const check = IconData(0xf3fd, fontFamily: 'AuthIcons');
  static const mailOpen = IconData(0xf64d, fontFamily: 'AuthIcons');
  static const mailDot = IconData(0xf649, fontFamily: 'AuthIcons');
  static const clock = IconData(0xf402, fontFamily: 'AuthIcons');
  static const refresh = IconData(0xf49a, fontFamily: 'AuthIcons');
  static const toastCheck = IconData(0xf3fe, fontFamily: 'AuthIcons');
  static const shield = IconData(0xf5ce, fontFamily: 'AuthIcons');
  static const clockAlert = IconData(0xf4be, fontFamily: 'AuthIcons');
  static const link = IconData(0xf6e5, fontFamily: 'AuthIcons');
  static const shieldLock = IconData(0xf6fe, fontFamily: 'AuthIcons');
  static const ring = IconData(0xf401, fontFamily: 'AuthIcons');
  static const chevron = IconData(0xf3d3, fontFamily: 'AuthIcons');
  static const close = IconData(0xf404, fontFamily: 'AuthIcons');
  static const search = IconData(0xf4a5, fontFamily: 'AuthIcons');
}

abstract final class AuthText() {
  static TextStyle _style(
    double size,
    double lineHeight,
    FontWeight weight,
    Color color, {
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    leadingDistribution: TextLeadingDistribution.even,
    decoration: TextDecoration.none,
  );

  static TextStyle get title26 =>
      _style(26, 32, FontWeight.w600, AuthColors.text, letterSpacing: -0.52);
  static TextStyle get big26 =>
      _style(26, 32, FontWeight.w700, AuthColors.text);
  static TextStyle get h1 => _style(22, 28, FontWeight.w700, AuthColors.text);
  static TextStyle get sub => _style(12, 16, FontWeight.w400, AuthColors.muted);
  static TextStyle get sub13 =>
      _style(13, 18, FontWeight.w400, AuthColors.muted);
  static TextStyle get label =>
      _style(12, 16, FontWeight.w500, AuthColors.text2);
  static TextStyle get input =>
      _style(15, 20, FontWeight.w400, AuthColors.text);
  static TextStyle get placeholder =>
      _style(15, 20, FontWeight.w400, AuthColors.placeholder);
  static TextStyle get error =>
      _style(12, 16, FontWeight.w400, AuthColors.error);
  static TextStyle get button => _style(14, 20, FontWeight.w600, Colors.white);
  static TextStyle get link =>
      _style(14, 20, FontWeight.w600, AuthColors.accentDark);
  static TextStyle get linkSmall =>
      _style(13, 20, FontWeight.w600, AuthColors.accentDark);
  static TextStyle get linkBold =>
      _style(13, 20, FontWeight.w700, AuthColors.accentDark);
  static TextStyle get alt => _style(13, 20, FontWeight.w400, AuthColors.muted);
  static TextStyle get or => _style(11, 20, FontWeight.w400, AuthColors.muted);
  static TextStyle get social =>
      _style(13, 20, FontWeight.w600, AuthColors.text);
  static TextStyle get footer =>
      _style(13, 20, FontWeight.w500, AuthColors.text2);
  static TextStyle get alert =>
      _style(12, 16, FontWeight.w400, AuthColors.error);
  static TextStyle get mail => _style(14, 20, FontWeight.w700, AuthColors.text);
  static TextStyle get step =>
      _style(13, 18, FontWeight.w400, AuthColors.text2);
  static TextStyle get stepNumber =>
      _style(12, 18, FontWeight.w700, AuthColors.accentDark);
  static TextStyle get note =>
      _style(12, 16, FontWeight.w400, AuthColors.muted);
  static TextStyle get hint =>
      _style(11, 14, FontWeight.w400, AuthColors.muted);
  static TextStyle get terms =>
      _style(12, 16, FontWeight.w400, AuthColors.text2);
  static TextStyle get termsLink => _style(
    12,
    16,
    FontWeight.w600,
    AuthColors.accentDark,
  ).copyWith(decoration: TextDecoration.underline);
  static TextStyle get profile =>
      _style(13, 20, FontWeight.w600, AuthColors.text2);
  static TextStyle get profileHint =>
      _style(11, 20, FontWeight.w500, AuthColors.muted);
  static TextStyle get cell => _style(20, 24, FontWeight.w700, AuthColors.text);
  static TextStyle get sheetTitle =>
      _style(17, 24, FontWeight.w600, AuthColors.text);
  static TextStyle get optionName =>
      _style(13, 20, FontWeight.w600, AuthColors.text);
  static TextStyle get optionSub =>
      _style(11, 14, FontWeight.w400, AuthColors.muted);
  static TextStyle get optionLanguage =>
      _style(14, 20, FontWeight.w500, AuthColors.text);
  static TextStyle get code =>
      _style(12, 20, FontWeight.w700, AuthColors.text2);
  static TextStyle get currency =>
      _style(11, 20, FontWeight.w600, AuthColors.accentDark);
  static TextStyle get avatar =>
      _style(15, 20, FontWeight.w600, AuthColors.accentDark);
  static TextStyle get toast => _style(13, 18, FontWeight.w500, Colors.white);
  static TextStyle get required =>
      _style(12, 16, FontWeight.w500, AuthColors.error);
}
