import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../home/home_style.dart';

abstract final class PublicColors() {
  static Color get border =>
      EgBrightness.pick(const Color(0xFFD3DCDE), EgTokens.darkBorderDefault);
  static Color get line =>
      EgBrightness.pick(const Color(0xFFDFE6E7), EgTokens.darkBorderDefault);
  static Color get headerLine =>
      EgBrightness.pick(const Color(0xFFD9E1E3), EgTokens.darkBorderDefault);
  static Color get ok =>
      EgBrightness.pick(const Color(0xFF067647), EgTokens.darkSuccessBorder);
  static Color get dark =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted);
  static Color get chevron =>
      EgBrightness.pick(const Color(0xFF9AAAAE), EgTokens.darkTextSubtle);
  static Color get dot =>
      EgBrightness.pick(const Color(0xFF9AAAAE), EgTokens.darkTextSubtle);
  static Color get circle =>
      EgBrightness.pick(const Color(0xFFF1F9FB), EgTokens.darkActionSubtle);
  static Color get pressed =>
      EgBrightness.pick(const Color(0xFFF1F6F7), EgTokens.darkBgMuted);
  static Color get track =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static const avatar = Color(0x1F1A6F84);
  static Color get dangerTint =>
      EgBrightness.pick(const Color(0xFFFEF3F2), EgTokens.darkDangerBg);
  static Color get badgeOnPhoto =>
      EgBrightness.pick(const Color(0xF2FFFFFF), const Color(0xF21F1F1F));
  static Color get selectChevron =>
      EgBrightness.pick(const Color(0xFF5B7076), EgTokens.darkTextSubtle);
}

abstract final class PublicIcons() {
  static const search = IconData(0xf4a5, fontFamily: 'AuthIcons');
  static const pin = IconData(0xf456, fontFamily: 'AuthIcons');
  static const phone = IconData(0xf4b9, fontFamily: 'AuthIcons');
  static const mail = IconData(0xf423, fontFamily: 'AuthIcons');
  static const chevron = IconData(0xf3d3, fontFamily: 'AuthIcons');
  static const chevronDown = IconData(0xf5d5, fontFamily: 'AuthIcons');
  static const check = IconData(0xf3fd, fontFamily: 'AuthIcons');
  static const emptyAgencies = IconData(0xf8b5, fontFamily: 'AuthIcons');
  static const emptyListings = IconData(0xf6ca, fontFamily: 'AuthIcons');
  static const emptyFavorites = IconData(0xf447, fontFamily: 'AuthIcons');
  static const emptyCategory = IconData(0xf442, fontFamily: 'AuthIcons');
  static const heartFilled = IconData(0xf443, fontFamily: 'AuthIcons');
  static const verified = IconData(0xf5cc, fontFamily: 'AuthIcons');
  static const star = IconData(0xf822, fontFamily: 'AuthIcons');
  static const report = IconData(0xf66f, fontFamily: 'AuthIcons');
  static const chat = IconData(0xf8bc, fontFamily: 'AuthIcons');
  static const toastCheck = IconData(0xf3fe, fontFamily: 'AuthIcons');
}

abstract final class PublicLayout() {
  static const gutter = 16.0;
  static const tapTarget = 44.0;
  static const controlHeight = 40.0;
  static const radius = 14.0;
}

abstract final class PublicText() {
  static TextStyle get body => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
  );
  static TextStyle get caption =>
      TextStyle(fontSize: 12, height: 16 / 12, color: HomeColors.muted);
  static TextStyle get tiny =>
      TextStyle(fontSize: 11, height: 14 / 11, color: HomeColors.muted);
  static TextStyle get heading => TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
  );
  static TextStyle get price => TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
  );
}
