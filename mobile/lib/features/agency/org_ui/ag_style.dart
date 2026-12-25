import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';

/// Jetons des planches agence (variables CSS `:root` des maquettes).
abstract final class AgC() {
  static Color get bg =>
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
  static Color get box =>
      EgBrightness.pick(const Color(0xFFD3DCDE), EgTokens.darkBorderDefault);
  static Color get line =>
      EgBrightness.pick(const Color(0xFFDFE6E7), EgTokens.darkBorderDefault);
  static Color get text =>
      EgBrightness.pick(const Color(0xFF14202A), EgTokens.darkTextDefault);
  static Color get text2 =>
      EgBrightness.pick(const Color(0xFF334349), EgTokens.darkTextMuted);
  static Color get muted =>
      EgBrightness.pick(const Color(0xFF5F7176), EgTokens.darkTextSubtle);
  static Color get accent =>
      EgBrightness.pick(const Color(0xFF1A6F84), EgTokens.darkActionOnSubtle);
  static Color get accentDark =>
      EgBrightness.pick(const Color(0xFF145A6B), EgTokens.darkActionOnSubtle);
  static Color get accentTint =>
      EgBrightness.pick(const Color(0xFFE3F1F5), EgTokens.darkActionSubtle);
  static Color get selected =>
      EgBrightness.pick(const Color(0xFFEDF5F7), EgTokens.darkActionSubtle);
  static Color get error =>
      EgBrightness.pick(const Color(0xFFB42318), EgTokens.darkTextDanger);
  static Color get errorTint =>
      EgBrightness.pick(const Color(0xFFFEF3F2), EgTokens.darkDangerBg);
  static Color get ok =>
      EgBrightness.pick(const Color(0xFF067647), EgTokens.darkSuccessBorder);
  static Color get okTint =>
      EgBrightness.pick(const Color(0xFFECFDF3), EgTokens.darkSuccessBg);
  static Color get warn =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted);
  static Color get warnTint =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get control =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
  static Color get disabled =>
      EgBrightness.pick(const Color(0xFFE3EAEC), EgTokens.darkBgDisabled);
  static Color get onDisabled =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
  static Color get chevron =>
      EgBrightness.pick(const Color(0xFF9AAAAE), EgTokens.darkTextSubtle);
  static Color get dangerLine =>
      EgBrightness.pick(const Color(0xFFE4B8B3), EgTokens.darkDangerBorder);
  static const scrim = Color(0x6614202A);
  static Color get switchOff =>
      EgBrightness.pick(const Color(0xFFC4CFD1), EgTokens.darkBorderToggle);
}

/// Disposition commune : gouttière de 16 px, 12 px entre blocs, pied flottant
/// à 26 px des bords.
abstract final class AgLayout() {
  static const gutter = 16.0;
  static const gap = 12.0;
  static const dockInset = 26.0;
  static const dockReserve = 96.0;
  static const radius = 14.0;
  static const rowPadding = EdgeInsets.symmetric(horizontal: 14, vertical: 12);
}

/// Glyphes de la police `AuthIcons` utilisés par les planches agence ; un code
/// absent d'ici se déclare en constante `IconData(0x…, fontFamily: 'AuthIcons')`.
abstract final class AgIcons() {
  static const back = IconData(0xf3cf, fontFamily: 'AuthIcons');
  static const plus = IconData(0xf489, fontFamily: 'AuthIcons');
  static const bell = IconData(0xf3e1, fontFamily: 'AuthIcons');
  static const search = IconData(0xf4a5, fontFamily: 'AuthIcons');
  static const check = IconData(0xf3fd, fontFamily: 'AuthIcons');
  static const toastCheck = IconData(0xf3fe, fontFamily: 'AuthIcons');
  static const close = IconData(0xf404, fontFamily: 'AuthIcons');
  static const chevronDown = IconData(0xf5d5, fontFamily: 'AuthIcons');
  static const chevronUp = IconData(0xf5e5, fontFamily: 'AuthIcons');
  static const chevronRight = IconData(0xf3d3, fontFamily: 'AuthIcons');
  static const edit = IconData(0xf37e, fontFamily: 'AuthIcons');
  static const eye = IconData(0xf424, fontFamily: 'AuthIcons');
  static const eyeOff = IconData(0xf662, fontFamily: 'AuthIcons');
  static const trash = IconData(0xf4c4, fontFamily: 'AuthIcons');
  static const warning = IconData(0xf660, fontFamily: 'AuthIcons');
  static const info = IconData(0xf44c, fontFamily: 'AuthIcons');
  static const lock = IconData(0xf4c8, fontFamily: 'AuthIcons');
  static const more = IconData(0xf46a, fontFamily: 'AuthIcons');
  static const person = IconData(0xf47f, fontFamily: 'AuthIcons');
  static const emptyBox = IconData(0xf447, fontFamily: 'AuthIcons');
  static const send = IconData(0xf422, fontFamily: 'AuthIcons');
  static const minus = IconData(0xf70f, fontFamily: 'AuthIcons');
  static const filter = IconData(0xf7dc, fontFamily: 'AuthIcons');
  static const undo = IconData(0xf3ff, fontFamily: 'AuthIcons');
}

abstract final class AgText() {
  static TextStyle get title => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: AgC.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static TextStyle get caption =>
      TextStyle(fontSize: 12, height: 16 / 12, color: AgC.muted);
  static TextStyle get tiny =>
      TextStyle(fontSize: 11, height: 14 / 11, color: AgC.muted);
  static TextStyle get body =>
      TextStyle(fontSize: 14, height: 20 / 14, color: AgC.text);
  static TextStyle get input =>
      TextStyle(fontSize: 15, height: 20 / 15, color: AgC.text);
  static TextStyle get label => TextStyle(
    fontSize: 13,
    height: 17 / 13,
    fontWeight: FontWeight.w500,
    color: AgC.text2,
  );
  static TextStyle get error =>
      TextStyle(fontSize: 12, height: 16 / 12, color: AgC.error);
  static TextStyle get section => TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: AgC.text,
  );
  static TextStyle get amount => TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: AgC.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static TextStyle get bigTitle => TextStyle(
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w600,
    letterSpacing: -.52,
    color: AgC.text,
  );
}
