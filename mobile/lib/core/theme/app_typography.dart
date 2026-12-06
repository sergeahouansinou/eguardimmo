import 'package:flutter/material.dart';

/// Échelle typographique compacte (Inter) : les écrans lisent
/// `Theme.of(context).textTheme` et ne déclarent jamais de `fontSize`.
abstract final class AppTypography() {
  static const String family = 'Inter';

  static TextStyle _style(
    double size,
    double lineHeight,
    FontWeight weight,
    Color color, {
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    letterSpacing: letterSpacing,
    color: color,
  );

  static TextTheme textTheme(Color text, Color muted) => TextTheme(
    headlineSmall: _style(20, 26, FontWeight.w700, text, letterSpacing: -.3),
    titleLarge: _style(17, 22, FontWeight.w600, text, letterSpacing: -.2),
    titleMedium: _style(15, 20, FontWeight.w600, text, letterSpacing: -.1),
    titleSmall: _style(13, 18, FontWeight.w600, text),
    bodyLarge: _style(15, 21, FontWeight.w400, text),
    bodyMedium: _style(14, 20, FontWeight.w400, text),
    bodySmall: _style(12, 16, FontWeight.w400, muted),
    labelLarge: _style(14, 18, FontWeight.w600, text),
    labelMedium: _style(13, 16, FontWeight.w500, text),
    labelSmall: _style(11, 14, FontWeight.w500, muted),
  );
}
