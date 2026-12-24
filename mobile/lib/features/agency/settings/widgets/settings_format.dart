/// Formats partagés des planches de paramètres.
abstract final class SettingsFormat() {
  /// Taux en points de base : 800 donne « 8,0 ».
  static String rate(int basisPoints) =>
      '${basisPoints ~/ 100},${(basisPoints % 100) ~/ 10}';

  /// « 10,0 » ou « 8.5 » vers des points de base, sans flottant ; null si le
  /// texte n'est pas un taux d'au plus 100 avec une décimale.
  static int? parseRate(String text) {
    final match = RegExp(r'^(\d{1,3})(?:[.,](\d))?$').firstMatch(text.trim());
    if (match == null) return null;
    final whole = int.parse(match.group(1)!);
    final tenth = int.parse(match.group(2) ?? '0');
    final basisPoints = whole * 100 + tenth * 10;
    return basisPoints > 10000 ? null : basisPoints;
  }

  /// Indice IRL : « 145,27 » donne 14527 centièmes ; null si invalide.
  static int? parseIndex(String text) {
    final match = RegExp(r'^(\d{2,3})(?:[.,](\d{1,2}))?$')
        .firstMatch(text.trim());
    if (match == null) return null;
    final hundredths = (match.group(2) ?? '').padRight(2, '0');
    return int.parse(match.group(1)!) * 100 + int.parse(hundredths);
  }

  static String index(int hundredths) =>
      '${hundredths ~/ 100},${(hundredths % 100).toString().padLeft(2, '0')}';

  static String corrections(int count) =>
      count == 1 ? '1 champ à corriger.' : '$count champs à corriger.';
}

/// Symbole de la devise d'une organisation, pour les libellés de montants.
abstract final class SettingsCurrency() {
  static String symbol(String code) => switch (code) {
    'EUR' => '€',
    'XOF' || 'XAF' => 'FCFA',
    _ => code,
  };

  static String name(String code) => switch (code) {
    'EUR' => 'Euro (EUR)',
    'XOF' => 'Franc CFA BCEAO (XOF)',
    'XAF' => 'Franc CFA BEAC (XAF)',
    'CAD' => 'Dollar canadien (CAD)',
    'CHF' => 'Franc suisse (CHF)',
    _ => code,
  };
}
