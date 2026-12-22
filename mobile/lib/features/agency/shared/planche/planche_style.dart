import 'package:flutter/material.dart';

import '../../../sebook/widgets/home/home_style.dart';

abstract final class PlancheColors() {
  static const background = HomeColors.background;
  static const surface = HomeColors.surface;
  static const white = HomeColors.white;
  static const line = Color(0xFFDFE6E7);
  static const menuLine = Color(0xFFE6ECED);
  static const border = HomeColors.control;
  static const hairline = Color(0xFFD9E1E3);
  static const text = HomeColors.text;
  static const text2 = HomeColors.text2;
  static const muted = HomeColors.muted;
  static const subtle = Color(0xFF5B7076);
  static const placeholder = Color(0xFF7F9195);
  static const chevron = Color(0xFF9AAAAE);
  static const accent = HomeColors.accent;
  static const accentDark = HomeColors.accentDark;
  static const accentTint = HomeColors.accentTint;
  static const accentSoft = HomeColors.chipSelected;
  static const infoTint = Color(0xFFF1F9FB);
  static const ringBorder = Color(0xFFBFD8DF);
  static const ok = Color(0xFF17B26A);
  static const okDark = Color(0xFF067647);
  static const okTint = Color(0xFFECFDF3);
  static const warnDark = Color(0xFF0B2E38);
  static const warnTint = Color(0xFFE9EEF0);
  static const warnSoft = HomeColors.pin;
  static const error = HomeColors.error;
  static const errorTint = Color(0xFFFEF3F2);
  static const errorBorder = Color(0xFFE4B8B3);
  static const switchOff = Color(0xFFC4CFD1);
  static const control = Color(0xFF7F9195);
  static const night = HomeColors.text;
  static const scrim = Color(0x6614202A);
  static const thumbTop = HomeColors.thumbTop;
  static const thumbBottom = HomeColors.thumbBottom;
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
  static const t1 = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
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
  static const body = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    color: PlancheColors.text,
  );
  static const bodyInput = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    color: PlancheColors.text,
  );
  static const heading = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static const section = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static const amount = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const label = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: PlancheColors.text2,
  );
  static const error = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    color: PlancheColors.error,
  );
  static const kvr = TextStyle(
    fontSize: 13,
    height: 20 / 13,
    color: PlancheColors.muted,
  );
  static const kvrValue = TextStyle(
    fontSize: 13,
    height: 20 / 13,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static const title = TextStyle(
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w600,
    letterSpacing: -.52,
    color: PlancheColors.text,
  );
  static const titleLg = TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -.4,
    color: PlancheColors.text,
  );
  static const titleXl = TextStyle(
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -.36,
    color: PlancheColors.text,
  );
  static const detailTitle = TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: PlancheColors.text,
  );
  static const button = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
  );
}
