import 'package:flutter/material.dart';

import '../../../features/sebook/widgets/home/home_style.dart';
import '../../theme/brightness.dart';
import '../../theme/tokens.dart';

/// Jetons CSS des planches (feuille partagée, dernières règles gagnantes).
/// Les valeurs identiques à l'accueil réutilisent [HomeColors].
abstract final class PlancheColors() {
  static Color get background => HomeColors.background;
  static Color get surface => HomeColors.surface;
  static Color get card => HomeColors.card;
  static const onAccent = HomeColors.onAccent;
  static const accentFill = HomeColors.accentFill;
  static const accentDarkFill = HomeColors.accentDarkFill;
  static const errorFill = HomeColors.errorFill;
  static Color get inkFill => HomeColors.inkFill;
  static const nightFill = Color(0xFF0B2E38);
  static Color get text => HomeColors.text;
  static Color get text2 => HomeColors.text2;
  static Color get muted => HomeColors.muted;
  static Color get accent => HomeColors.accent;
  static Color get accentDark => HomeColors.accentDark;
  static Color get accentTint => HomeColors.accentTint;
  static Color get selected => HomeColors.chipSelected;
  static Color get box => HomeColors.control;
  static Color get error => HomeColors.error;

  static Color get line =>
      EgBrightness.pick(const Color(0xFFDFE6E7), EgTokens.darkBorderDefault);
  static Color get border =>
      EgBrightness.pick(const Color(0xFFD9E1E3), EgTokens.darkBorderDefault);
  static Color get infoTint =>
      EgBrightness.pick(const Color(0xFFF1F9FB), EgTokens.darkActionSubtle);
  static Color get errorTint =>
      EgBrightness.pick(const Color(0xFFFEF3F2), EgTokens.darkDangerBg);
  static Color get errorBorder =>
      EgBrightness.pick(const Color(0xFFE4B8B3), EgTokens.darkDangerBorder);
  static Color get ok =>
      EgBrightness.pick(const Color(0xFF17B26A), EgTokens.darkSuccessBorder);
  static Color get okDark =>
      EgBrightness.pick(const Color(0xFF067647), EgTokens.darkSuccessBorder);
  static Color get okTint =>
      EgBrightness.pick(const Color(0xFFECFDF3), EgTokens.darkSuccessBg);
  static Color get warning =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted);
  static Color get warningTint =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get control =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
  static Color get toggleOff =>
      EgBrightness.pick(const Color(0xFFC4CFD1), EgTokens.darkBorderToggle);
  static Color get avatarBorder =>
      EgBrightness.pick(const Color(0xFFBFD8DF), EgTokens.darkBorderToggle);
  static const avatarLargeFill = Color(0x1F1A6F84);
  static Color get chevron =>
      EgBrightness.pick(const Color(0xFF9AAAAE), EgTokens.darkTextSubtle);
  static Color get pressed =>
      EgBrightness.pick(const Color(0xFFF1F6F7), EgTokens.darkBgMuted);
  static Color get disabledFill =>
      EgBrightness.pick(const Color(0xFFE3EAEC), EgTokens.darkBgDisabled);
  static Color get disabledText =>
      EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle);
  static Color get segmentTrack =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static const scrim = Color(0x6614202A);
  static const toast = Color(0xFF14202A);
  static Color get dockTop =>
      EgBrightness.pick(const Color(0xB8FFFFFF), const Color(0xB81F1F1F));
  static Color get dockBottom =>
      EgBrightness.pick(const Color(0x80FFFFFF), const Color(0x801F1F1F));
  static Color get dockBase =>
      EgBrightness.pick(const Color(0x66F6F8F8), const Color(0x66181818));
  static Color get dockBorder =>
      EgBrightness.pick(const Color(0x1F14202A), const Color(0x1FFFFFFF));
  static Color get ghostFill =>
      EgBrightness.pick(const Color(0xDBFFFFFF), const Color(0xDB1F1F1F));
}

/// Mesures communes des écrans « sh-top det ».
abstract final class PlancheLayout() {
  static const screenInset = 10.0;
  static const gutter = 16.0;
  static const edge = screenInset + gutter;
  static const gap = 12.0;
  static const tap = 44.0;
  static const rowMinHeight = 52.0;
  static const cardRadius = 14.0;
  static const fieldRadius = 10.0;
  static const controlHeight = 40.0;
  static const dockSpace = 88.0;
  static const dockMaxBottom = 24.0;
  static const dockMinBottom = 12.0;
  static const cardPadding = EdgeInsets.symmetric(horizontal: 14, vertical: 12);
}

/// Teintes sémantiques : ok, wa, er, in, gr des planches.
enum PlancheTone() {
  ok,
  warning,
  danger,
  info,
  neutral;

  Color get color => switch (this) {
    ok => PlancheColors.okDark,
    warning => PlancheColors.warning,
    danger => PlancheColors.error,
    info => PlancheColors.accentDark,
    neutral => PlancheColors.muted,
  };

  Color get tint => switch (this) {
    ok => PlancheColors.okTint,
    warning => PlancheColors.warningTint,
    danger => PlancheColors.errorTint,
    info => PlancheColors.infoTint,
    neutral => PlancheColors.surface,
  };
}

/// Styles texte `.t1 .t2 .t3 .h .amt` et dérivés (Inter via le thème).
abstract final class PlancheText() {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle get t1 => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
    fontFeatures: _tabular,
  );
  static TextStyle get rowTitle => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    color: PlancheColors.text,
    fontFeatures: _tabular,
  );
  static TextStyle get t2 =>
      TextStyle(fontSize: 12, height: 16 / 12, color: PlancheColors.muted);
  static TextStyle get t3 =>
      TextStyle(fontSize: 11, height: 14 / 11, color: PlancheColors.muted);
  static TextStyle get h => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static TextStyle get amt => TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
    fontFeatures: _tabular,
  );
  static TextStyle get body =>
      TextStyle(fontSize: 14, height: 20 / 14, color: PlancheColors.text2);
  static TextStyle get section => TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static TextStyle get label => TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: PlancheColors.text2,
  );
  static TextStyle get groupedLabel => TextStyle(
    fontSize: 13,
    height: 17 / 13,
    fontWeight: FontWeight.w500,
    color: PlancheColors.text2,
  );
  static TextStyle get error =>
      TextStyle(fontSize: 12, height: 16 / 12, color: PlancheColors.error);
  static TextStyle get input =>
      TextStyle(fontSize: 15, height: 20 / 15, color: PlancheColors.text);
  static TextStyle get button =>
      TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600);
  static TextStyle get keyValue =>
      TextStyle(fontSize: 13, height: 18 / 13, color: PlancheColors.muted);
  static TextStyle get sheetTitle => TextStyle(
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static TextStyle get option =>
      TextStyle(fontSize: 15, height: 20 / 15, color: PlancheColors.text);
  static TextStyle get dialogTitle => TextStyle(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static TextStyle get toast => TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    color: PlancheColors.onAccent,
  );
}

/// Durée d'animation des composants, nulle si le système réduit les mouvements.
Duration plancheMotion(BuildContext context, [int milliseconds = 150]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);
