import 'package:flutter/material.dart';

import '../../../features/sebook/widgets/home/home_style.dart';

/// Jetons CSS des planches (feuille partagée, dernières règles gagnantes).
/// Les valeurs identiques à l'accueil réutilisent [HomeColors].
abstract final class PlancheColors() {
  static const background = HomeColors.background;
  static const surface = HomeColors.surface;
  static const white = HomeColors.white;
  static const text = HomeColors.text;
  static const text2 = HomeColors.text2;
  static const muted = HomeColors.muted;
  static const accent = HomeColors.accent;
  static const accentDark = HomeColors.accentDark;
  static const accentTint = HomeColors.accentTint;
  static const selected = HomeColors.chipSelected;
  static const box = HomeColors.control;
  static const error = HomeColors.error;

  static const line = Color(0xFFDFE6E7);
  static const border = Color(0xFFD9E1E3);
  static const infoTint = Color(0xFFF1F9FB);
  static const errorTint = Color(0xFFFEF3F2);
  static const errorBorder = Color(0xFFE4B8B3);
  static const ok = Color(0xFF17B26A);
  static const okDark = Color(0xFF067647);
  static const okTint = Color(0xFFECFDF3);
  static const warning = Color(0xFF0B2E38);
  static const warningTint = Color(0xFFE9EEF0);
  static const control = Color(0xFF7F9195);
  static const toggleOff = Color(0xFFC4CFD1);
  static const avatarBorder = Color(0xFFBFD8DF);
  static const avatarLargeFill = Color(0x1F1A6F84);
  static const chevron = Color(0xFF9AAAAE);
  static const pressed = Color(0xFFF1F6F7);
  static const disabledFill = Color(0xFFE3EAEC);
  static const disabledText = Color(0xFF7F9195);
  static const segmentTrack = Color(0xFFE9EEF0);
  static const scrim = Color(0x6614202A);
  static const toast = Color(0xFF14202A);
  static const dockTop = Color(0xB8FFFFFF);
  static const dockBottom = Color(0x80FFFFFF);
  static const dockBase = Color(0x66F6F8F8);
  static const dockBorder = Color(0x1F14202A);
  static const ghostFill = Color(0xDBFFFFFF);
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

  static const t1 = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
    fontFeatures: _tabular,
  );
  static const rowTitle = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    color: PlancheColors.text,
    fontFeatures: _tabular,
  );
  static const t2 = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    color: PlancheColors.muted,
  );
  static const t3 = TextStyle(
    fontSize: 11,
    height: 14 / 11,
    color: PlancheColors.muted,
  );
  static const h = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static const amt = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
    fontFeatures: _tabular,
  );
  static const body = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    color: PlancheColors.text2,
  );
  static const section = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static const label = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: PlancheColors.text2,
  );
  static const groupedLabel = TextStyle(
    fontSize: 13,
    height: 17 / 13,
    fontWeight: FontWeight.w500,
    color: PlancheColors.text2,
  );
  static const error = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    color: PlancheColors.error,
  );
  static const input = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    color: PlancheColors.text,
  );
  static const button = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
  );
  static const keyValue = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    color: PlancheColors.muted,
  );
  static const sheetTitle = TextStyle(
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static const option = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    color: PlancheColors.text,
  );
  static const dialogTitle = TextStyle(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static const toast = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    color: PlancheColors.white,
  );
}

/// Durée d'animation des composants, nulle si le système réduit les mouvements.
Duration plancheMotion(BuildContext context, [int milliseconds = 150]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);
