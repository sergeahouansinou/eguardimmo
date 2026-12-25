import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';

abstract final class KitColors() {
  static Color get background =>
      EgBrightness.pick(const Color(0xFFF6F8F8), EgTokens.darkBgPage);
  static Color get surface =>
      EgBrightness.pick(const Color(0xFFEEF2F2), EgTokens.darkBgMuted);
  static Color get segment =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get card =>
      EgBrightness.pick(const Color(0xFFFFFFFF), EgTokens.darkBgSurface);
  static const onAccent = Color(0xFFFFFFFF);
  static const accentFill = Color(0xFF1A6F84);
  static const accentDarkFill = Color(0xFF145A6B);
  static const errorFill = Color(0xFFB42318);
  static Color get inkFill =>
      EgBrightness.pick(const Color(0xFF14202A), const Color(0xFF334349));
  static Color get border =>
      EgBrightness.pick(const Color(0xFFD3DCDE), EgTokens.darkBorderDefault);
  static Color get line =>
      EgBrightness.pick(const Color(0xFFDFE6E7), EgTokens.darkBorderDefault);
  static Color get frame =>
      EgBrightness.pick(const Color(0xFFD9E1E3), EgTokens.darkBorderDefault);
  static Color get text =>
      EgBrightness.pick(const Color(0xFF14202A), EgTokens.darkTextDefault);
  static Color get text2 =>
      EgBrightness.pick(const Color(0xFF334349), EgTokens.darkTextMuted);
  static Color get muted =>
      EgBrightness.pick(const Color(0xFF5F7176), EgTokens.darkTextSubtle);
  static Color get control =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
  static Color get toggleOff =>
      EgBrightness.pick(const Color(0xFFC4CFD1), EgTokens.darkBorderToggle);
  static Color get accent =>
      EgBrightness.pick(const Color(0xFF1A6F84), EgTokens.darkActionOnSubtle);
  static Color get accentDark =>
      EgBrightness.pick(const Color(0xFF145A6B), EgTokens.darkActionOnSubtle);
  static Color get accentTint =>
      EgBrightness.pick(const Color(0xFFE3F1F5), EgTokens.darkActionSubtle);
  static Color get accentPale =>
      EgBrightness.pick(const Color(0xFFF1F9FB), EgTokens.darkActionSubtle);
  static Color get error =>
      EgBrightness.pick(const Color(0xFFB42318), EgTokens.darkTextDanger);
  static Color get errorTint =>
      EgBrightness.pick(const Color(0xFFFEF3F2), EgTokens.darkDangerBg);
  static Color get ok =>
      EgBrightness.pick(const Color(0xFF17B26A), EgTokens.darkSuccessBorder);
  static Color get okDark =>
      EgBrightness.pick(const Color(0xFF067647), EgTokens.darkSuccessBorder);
  static Color get okTint =>
      EgBrightness.pick(const Color(0xFFECFDF3), EgTokens.darkSuccessBg);
  static Color get night =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted);
  static Color get nightTint =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get disabledFill =>
      EgBrightness.pick(const Color(0xFFE3EAEC), EgTokens.darkBgDisabled);
  static Color get disabledText =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
}

abstract final class KitIcons() {
  static const back = IconData(0xf3cf, fontFamily: 'AuthIcons');
  static const plus = IconData(0xf489, fontFamily: 'AuthIcons');
  static const plusCircle = IconData(0xf48a, fontFamily: 'AuthIcons');
  static const bell = IconData(0xf3e1, fontFamily: 'AuthIcons');
  static const search = IconData(0xf4a5, fontFamily: 'AuthIcons');
  static const chevronDown = IconData(0xf5d5, fontFamily: 'AuthIcons');
  static const chevronRight = IconData(0xf3d3, fontFamily: 'AuthIcons');
  static const check = IconData(0xf3fd, fontFamily: 'AuthIcons');
  static const toastCheck = IconData(0xf3fe, fontFamily: 'AuthIcons');
  static const close = IconData(0xf404, fontFamily: 'AuthIcons');
  static const warning = IconData(0xf660, fontFamily: 'AuthIcons');
  static const people = IconData(0xf741, fontFamily: 'AuthIcons');
  static const person = IconData(0xf47d, fontFamily: 'AuthIcons');
  static const camera = IconData(0xf3f5, fontFamily: 'AuthIcons');
  static const gallery = IconData(0xf767, fontFamily: 'AuthIcons');
  static const file = IconData(0xf732, fontFamily: 'AuthIcons');
  static const download = IconData(0xf4ed, fontFamily: 'AuthIcons');
  static const mail = IconData(0xf422, fontFamily: 'AuthIcons');
  static const undo = IconData(0xf3ff, fontFamily: 'AuthIcons');
}

abstract final class KitLayout() {
  static const gutter = 26.0;
  static const sheetSide = 10.0;
  static const sheetBottom = 18.0;
  static const sheetRadius = 22.0;
  static const dockBottom = 24.0;
  static const dockReserve = 108.0;
  static const bodyGap = 12.0;
}

abstract final class KitText() {
  static const family = 'Inter';

  static TextStyle get title => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: KitColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static TextStyle get sub =>
      TextStyle(fontSize: 12, height: 16 / 12, color: KitColors.muted);
  static TextStyle get tiny =>
      TextStyle(fontSize: 11, height: 14 / 11, color: KitColors.muted);
  static TextStyle get body =>
      TextStyle(fontSize: 15, height: 20 / 15, color: KitColors.text);
  static TextStyle get label => TextStyle(
    fontSize: 13,
    height: 17 / 13,
    fontWeight: FontWeight.w500,
    color: KitColors.text2,
  );
  static TextStyle get section => TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: KitColors.text,
  );
  static TextStyle get error =>
      TextStyle(fontSize: 12, height: 16 / 12, color: KitColors.error);
  static TextStyle get link => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: KitColors.accentDark,
  );
}

abstract final class KitIcon() {
  static Widget glyph(IconData icon, {double size = 20, Color? color}) =>
      ExcludeSemantics(
        child: Icon(icon, size: size, color: color ?? KitColors.text2),
      );
}
