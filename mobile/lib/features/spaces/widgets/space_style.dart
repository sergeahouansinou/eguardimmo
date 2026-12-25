import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../sebook/widgets/home/home_style.dart';

export '../../sebook/widgets/home/home_style.dart';

abstract final class SpColors() {
  static Color get line =>
      EgBrightness.pick(const Color(0xFFDFE6E7), EgTokens.darkBorderDefault);
  static Color get rule =>
      EgBrightness.pick(const Color(0xFFE6ECED), EgTokens.darkBorderDefault);
  static Color get dot =>
      EgBrightness.pick(const Color(0xFF9AAAAE), EgTokens.darkTextSubtle);
  static Color get okDark =>
      EgBrightness.pick(const Color(0xFF067647), EgTokens.darkSuccessBorder);
  static Color get okTint =>
      EgBrightness.pick(const Color(0xFFECFDF3), EgTokens.darkSuccessBg);
  static Color get warnDark =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted);
  static Color get warnTint =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get infoTint =>
      EgBrightness.pick(const Color(0xFFF1F9FB), EgTokens.darkActionSubtle);
  static Color get errorTint =>
      EgBrightness.pick(const Color(0xFFFEF3F2), EgTokens.darkDangerBg);
  static Color get track =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get arrow =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
}

abstract final class SpIcons() {
  static const seeAll = IconData(0xf49a, fontFamily: 'AuthIcons');
  static const recorded = IconData(0xf8ed, fontFamily: 'AuthIcons');
  static const cancelled = IconData(0xf405, fontFamily: 'AuthIcons');
  static const info = IconData(0xf44c, fontFamily: 'AuthIcons');
  static const sepa = IconData(0xf516, fontFamily: 'AuthIcons');
  static const secureCard = IconData(0xf4c9, fontFamily: 'AuthIcons');
  static const hint = IconData(0xf5cb, fontFamily: 'AuthIcons');
  static const wrench = IconData(0xf6ee, fontFamily: 'AuthIcons');
  static const emptyIncident = IconData(0xf65c, fontFamily: 'AuthIcons');
  static const camera = IconData(0xf3f5, fontFamily: 'AuthIcons');
  static const repeat = IconData(0xf402, fontFamily: 'AuthIcons');
  static const addDetails = IconData(0xf48a, fontFamily: 'AuthIcons');
  static const back = IconData(0xf3cf, fontFamily: 'AuthIcons');
  static const chevron = IconData(0xf3d3, fontFamily: 'AuthIcons');
  static const chevronDown = IconData(0xf5d5, fontFamily: 'AuthIcons');
  static const check = IconData(0xf3fd, fontFamily: 'AuthIcons');
  static const checkCircle = IconData(0xf3fe, fontFamily: 'AuthIcons');
  static const close = IconData(0xf404, fontFamily: 'AuthIcons');
  static const emptyDocuments = IconData(0xf434, fontFamily: 'AuthIcons');
  static const download = IconData(0xf4ed, fontFamily: 'AuthIcons');
  static const copy = IconData(0xf634, fontFamily: 'AuthIcons');
  static const phone = IconData(0xf4b8, fontFamily: 'AuthIcons');
  static const chat = IconData(0xf3fb, fontFamily: 'AuthIcons');
  static const open = IconData(0xf424, fontFamily: 'AuthIcons');
  static const pay = IconData(0xf616, fontFamily: 'AuthIcons');
  static const menu = IconData(0xf8da, fontFamily: 'AuthIcons');
  static const search = IconData(0xf4a5, fontFamily: 'AuthIcons');
  static const plus = IconData(0xf489, fontFamily: 'AuthIcons');
  static const warning = IconData(0xf66f, fontFamily: 'AuthIcons');
  static const send = IconData(0xf734, fontFamily: 'AuthIcons');
  static const mic = IconData(0xf460, fontFamily: 'AuthIcons');
  static const lock = IconData(0xf6ff, fontFamily: 'AuthIcons');
  static const upload = IconData(0xf732, fontFamily: 'AuthIcons');
  static const image = IconData(0xf767, fontFamily: 'AuthIcons');
  static const calendar = IconData(0xf4be, fontFamily: 'AuthIcons');
  static const pin = IconData(0xf456, fontFamily: 'AuthIcons');
  static const person = IconData(0xf47d, fontFamily: 'AuthIcons');
  static const bell = IconData(0xf3e1, fontFamily: 'AuthIcons');
  static const more = IconData(0xf46a, fontFamily: 'AuthIcons');
  static const home = IconData(0xf447, fontFamily: 'AuthIcons');
  static const homeFill = IconData(0xf6ca, fontFamily: 'AuthIcons');
  static const receipt = IconData(0xf638, fontFamily: 'AuthIcons');
  static const receiptFill = IconData(0xf639, fontFamily: 'AuthIcons');
  static const incident = IconData(0xf660, fontFamily: 'AuthIcons');
  static const incidentFill = IconData(0xf661, fontFamily: 'AuthIcons');
  static const docs = IconData(0xf38a, fontFamily: 'AuthIcons');
  static const docsFill = IconData(0xf435, fontFamily: 'AuthIcons');
  static const building = IconData(0xf8b5, fontFamily: 'AuthIcons');
  static const transfer = IconData(0xf50b, fontFamily: 'AuthIcons');
}

abstract final class SpText() {
  static TextStyle get title => TextStyle(
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
    letterSpacing: -.52,
  );
  static TextStyle get heading => TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
  );
  static TextStyle get strong => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static TextStyle get body =>
      TextStyle(fontSize: 14, height: 20 / 14, color: HomeColors.text);
  static TextStyle get support =>
      TextStyle(fontSize: 12, height: 16 / 12, color: HomeColors.muted);
  static TextStyle get tiny =>
      TextStyle(fontSize: 11, height: 14 / 11, color: HomeColors.muted);
  static TextStyle get amount => TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static TextStyle get row =>
      TextStyle(fontSize: 13, height: 18 / 13, color: HomeColors.text);
}
