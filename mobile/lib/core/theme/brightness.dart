import 'dart:ui';

/// Luminosité courante des jetons figés hors [ThemeData].
abstract final class EgBrightness() {
  static Brightness current = Brightness.light;

  static T pick<T>(T light, T dark) =>
      current == Brightness.dark ? dark : light;

  /// Teinte de texte réutilisée comme fond plein sous une encre blanche.
  static Color fill(Color ink) => current == Brightness.light
      ? ink
      : switch (ink.toARGB32()) {
          0xFFA9D5DF => const Color(0xFF1A6F84),
          0xFFF97066 => const Color(0xFFB42318),
          0xFFC4CFD1 => const Color(0xFF0B2E38),
          0xFFF6F8F8 => const Color(0xFF334349),
          0xFF17B26A => const Color(0xFF067647),
          _ => ink,
        };
}
