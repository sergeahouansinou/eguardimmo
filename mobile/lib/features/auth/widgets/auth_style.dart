import 'package:flutter/material.dart';

abstract final class AuthColors() {
  static const background = Color(0xFFF6F8F8);
  static const surface = Color(0xFFEEF2F2);
  static const line = Color(0xFFE8EEEF);
  static const rule = Color(0xFFD9E1E3);
  static const control = Color(0xFFD3DCDE);
  static const text = Color(0xFF14202A);
  static const text2 = Color(0xFF334349);
  static const muted = Color(0xFF5F7176);
  static const placeholder = Color(0xFF7F9195);
  static const accent = Color(0xFF1A6F84);
  static const accentDark = Color(0xFF145A6B);
  static const accentTint = Color(0xFFE3F1F5);
  static const accentFaint = Color(0xFFF1F9FB);
  static const accentBorder = Color(0xFFDCE9ED);
  static const infoBorder = Color(0xFFCFE0E5);
  static const warnBackground = Color(0xFFE9EEF0);
  static const warnBorder = Color(0xFFBFD8DF);
  static const warnText = Color(0xFF0B2E38);
  static const error = Color(0xFFB42318);
  static const errorTint = Color(0xFFFEF3F2);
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

  static final title26 = _style(
    26,
    32,
    FontWeight.w600,
    AuthColors.text,
    letterSpacing: -0.52,
  );
  static final big26 = _style(26, 32, FontWeight.w700, AuthColors.text);
  static final h1 = _style(22, 28, FontWeight.w700, AuthColors.text);
  static final sub = _style(12, 16, FontWeight.w400, AuthColors.muted);
  static final sub13 = _style(13, 18, FontWeight.w400, AuthColors.muted);
  static final label = _style(12, 16, FontWeight.w500, AuthColors.text2);
  static final input = _style(15, 20, FontWeight.w400, AuthColors.text);
  static final placeholder = _style(
    15,
    20,
    FontWeight.w400,
    AuthColors.placeholder,
  );
  static final error = _style(12, 16, FontWeight.w400, AuthColors.error);
  static final button = _style(14, 20, FontWeight.w600, Colors.white);
  static final link = _style(14, 20, FontWeight.w600, AuthColors.accentDark);
  static final linkSmall = _style(
    13,
    20,
    FontWeight.w600,
    AuthColors.accentDark,
  );
  static final linkBold = _style(
    13,
    20,
    FontWeight.w700,
    AuthColors.accentDark,
  );
  static final alt = _style(13, 20, FontWeight.w400, AuthColors.muted);
  static final or = _style(11, 20, FontWeight.w400, AuthColors.muted);
  static final social = _style(13, 20, FontWeight.w600, AuthColors.text);
  static final footer = _style(13, 20, FontWeight.w500, AuthColors.text2);
  static final alert = _style(12, 16, FontWeight.w400, AuthColors.error);
  static final mail = _style(14, 20, FontWeight.w700, AuthColors.text);
  static final step = _style(13, 18, FontWeight.w400, AuthColors.text2);
  static final stepNumber = _style(
    12,
    18,
    FontWeight.w700,
    AuthColors.accentDark,
  );
  static final note = _style(12, 16, FontWeight.w400, AuthColors.muted);
  static final hint = _style(11, 14, FontWeight.w400, AuthColors.muted);
  static final terms = _style(12, 16, FontWeight.w400, AuthColors.text2);
  static final termsLink = _style(
    12,
    16,
    FontWeight.w600,
    AuthColors.accentDark,
  ).copyWith(decoration: TextDecoration.underline);
  static final profile = _style(13, 20, FontWeight.w600, AuthColors.text2);
  static final profileHint = _style(11, 20, FontWeight.w500, AuthColors.muted);
  static final cell = _style(20, 24, FontWeight.w700, AuthColors.text);
  static final sheetTitle = _style(17, 24, FontWeight.w600, AuthColors.text);
  static final optionName = _style(13, 20, FontWeight.w600, AuthColors.text);
  static final optionSub = _style(11, 14, FontWeight.w400, AuthColors.muted);
  static final optionLanguage = _style(
    14,
    20,
    FontWeight.w500,
    AuthColors.text,
  );
  static final code = _style(12, 20, FontWeight.w700, AuthColors.text2);
  static final currency = _style(
    11,
    20,
    FontWeight.w600,
    AuthColors.accentDark,
  );
  static final avatar = _style(15, 20, FontWeight.w600, AuthColors.accentDark);
  static final toast = _style(13, 18, FontWeight.w500, Colors.white);
  static final required = _style(12, 16, FontWeight.w500, AuthColors.error);
}
