import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../sebook/widgets/home/home_style.dart';

abstract final class PlancheColors() {
  static Color get background => HomeColors.background;
  static Color get surface => HomeColors.surface;
  static Color get card => HomeColors.card;
  static const onAccent = HomeColors.onAccent;
  static const accentFill = HomeColors.accentFill;
  static const accentDarkFill = HomeColors.accentDarkFill;
  static const errorFill = HomeColors.errorFill;
  static Color get inkFill => HomeColors.inkFill;
  static Color get line =>
      EgBrightness.pick(const Color(0xFFDFE6E7), EgTokens.darkBorderDefault);
  static Color get menuLine =>
      EgBrightness.pick(const Color(0xFFE6ECED), EgTokens.darkBorderDefault);
  static Color get border => HomeColors.control;
  static Color get hairline =>
      EgBrightness.pick(const Color(0xFFD9E1E3), EgTokens.darkBorderDefault);
  static Color get text => HomeColors.text;
  static Color get text2 => HomeColors.text2;
  static Color get muted => HomeColors.muted;
  static Color get subtle =>
      EgBrightness.pick(const Color(0xFF5B7076), EgTokens.darkTextSubtle);
  static Color get placeholder =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
  static Color get chevron =>
      EgBrightness.pick(const Color(0xFF9AAAAE), EgTokens.darkTextSubtle);
  static Color get accent => HomeColors.accent;
  static Color get accentDark => HomeColors.accentDark;
  static Color get accentTint => HomeColors.accentTint;
  static Color get accentSoft => HomeColors.chipSelected;
  static Color get infoTint =>
      EgBrightness.pick(const Color(0xFFF1F9FB), EgTokens.darkActionSubtle);
  static Color get ringBorder =>
      EgBrightness.pick(const Color(0xFFBFD8DF), EgTokens.darkBorderToggle);
  static Color get ok =>
      EgBrightness.pick(const Color(0xFF17B26A), EgTokens.darkSuccessBorder);
  static Color get okDark =>
      EgBrightness.pick(const Color(0xFF067647), EgTokens.darkSuccessBorder);
  static Color get okTint =>
      EgBrightness.pick(const Color(0xFFECFDF3), EgTokens.darkSuccessBg);
  static Color get warnDark =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted);
  static Color get warnTint =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get warnSoft => HomeColors.pin;
  static Color get error => HomeColors.error;
  static Color get errorTint =>
      EgBrightness.pick(const Color(0xFFFEF3F2), EgTokens.darkDangerBg);
  static Color get errorBorder =>
      EgBrightness.pick(const Color(0xFFE4B8B3), EgTokens.darkDangerBorder);
  static Color get switchOff =>
      EgBrightness.pick(const Color(0xFFC4CFD1), EgTokens.darkBorderToggle);
  static Color get control =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
  static Color get night => HomeColors.text;
  static const scrim = Color(0x6614202A);
  static Color get thumbTop => HomeColors.thumbTop;
  static Color get thumbBottom => HomeColors.thumbBottom;
}

abstract final class PlancheLayout() {
  static const screenInset = HomeLayout.screenInset;
  static const gutter = 26.0;
  static const gap = 12.0;
  static const dockHeight = 50.0;
  static const dockBottom = 24.0;
  static const dockInset = 26.0;
  static const dockReserve = 88.0;
  static const control = 40.0;
  static const fieldHeight = 44.0;
  static const radius = 14.0;
  static const sheetRadius = 22.0;
  static const sheetInset = 10.0;
  static const sheetBottom = 18.0;
}

abstract final class PlancheText() {
  static TextStyle get t1 => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static TextStyle get t2 =>
      TextStyle(fontSize: 12, height: 16 / 12, color: PlancheColors.muted);
  static TextStyle get t3 =>
      TextStyle(fontSize: 11, height: 14 / 11, color: PlancheColors.muted);
  static TextStyle get body =>
      TextStyle(fontSize: 14, height: 20 / 14, color: PlancheColors.text);
  static TextStyle get bodyInput =>
      TextStyle(fontSize: 15, height: 20 / 15, color: PlancheColors.text);
  static TextStyle get heading => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static TextStyle get section => TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static TextStyle get amount => TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static TextStyle get label => TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: PlancheColors.text2,
  );
  static TextStyle get error =>
      TextStyle(fontSize: 12, height: 16 / 12, color: PlancheColors.error);
  static TextStyle get kvr =>
      TextStyle(fontSize: 13, height: 20 / 13, color: PlancheColors.muted);
  static TextStyle get kvrValue => TextStyle(
    fontSize: 13,
    height: 20 / 13,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static TextStyle get title => TextStyle(
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w600,
    letterSpacing: -.52,
    color: PlancheColors.text,
  );
  static TextStyle get titleLg => TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -.4,
    color: PlancheColors.text,
  );
  static TextStyle get titleXl => TextStyle(
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -.36,
    color: PlancheColors.text,
  );
  static TextStyle get detailTitle => TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static TextStyle get button =>
      TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600);
}
