import 'package:flutter/material.dart';

abstract final class AgColors() {
  static const background = Color(0xFFF6F8F8);
  static const surface = Color(0xFFEEF2F2);
  static const white = Color(0xFFFFFFFF);
  static const line = Color(0xFFE8EEEF);
  static const control = Color(0xFFD3DCDE);
  static const hairline = Color(0xFFDFE6E7);
  static const menuLine = Color(0xFFE6ECED);
  static const segment = Color(0xFFE9EEF0);
  static const text = Color(0xFF14202A);
  static const text2 = Color(0xFF334349);
  static const muted = Color(0xFF5F7176);
  static const faint = Color(0xFF9AAAAE);
  static const disabled = Color(0xFF7F9195);
  static const accent = Color(0xFF1A6F84);
  static const accentDark = Color(0xFF145A6B);
  static const accentTint = Color(0xFFE3F1F5);
  static const chipSelected = Color(0xFFEDF5F7);
  static const thumbEnd = Color(0xFFDCE9ED);
  static const error = Color(0xFFB42318);
  static const errorTint = Color(0xFFFEF3F2);
  static const success = Color(0xFF17B26A);
  static const successDark = Color(0xFF067647);
  static const successTint = Color(0xFFECFDF3);
  static const warning = Color(0xFF7FB8C7);
  static const warningDark = Color(0xFF0B2E38);
  static const warningTint = Color(0xFFE9EEF0);
  static const veil = Color(0x6614202A);
  static const sheetHandle = Color(0xFFC4CFD1);
}

abstract final class AgText() {
  static TextStyle of(
    double size,
    double line, {
    FontWeight weight = FontWeight.w400,
    Color color = AgColors.text,
    double? spacing,
    TextDecoration? decoration,
  }) => TextStyle(
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    color: color,
    letterSpacing: spacing,
    decoration: decoration,
    decorationColor: color,
  );

  static final big = of(26, 32, weight: FontWeight.w600, spacing: -.52);
  static final title = of(16, 24, weight: FontWeight.w600);
  static final sheetTitle = of(17, 24, weight: FontWeight.w600);
  static final row = of(14, 20, weight: FontWeight.w600);
  static final body = of(14, 20);
  static final label = of(
    13,
    17,
    weight: FontWeight.w500,
    color: AgColors.text2,
  );
  static final small = of(12, 16, color: AgColors.muted);
  static final tiny = of(11, 14, color: AgColors.muted);
  static final link = of(
    14,
    20,
    weight: FontWeight.w600,
    color: AgColors.accentDark,
    decoration: TextDecoration.underline,
  );
  static final linkSmall = of(
    12,
    20,
    weight: FontWeight.w600,
    color: AgColors.accentDark,
    decoration: TextDecoration.underline,
  );
  static final section = of(13, 18, weight: FontWeight.w600);
}

abstract final class AgLayout() {
  static const gutter = 16.0;
  static const radius = 14.0;
  static const control = 40.0;
  static const sheetInset = 10.0;
}
