import 'formatters.dart';

/// Saisie d'un montant en unités majeures (« 1 250,50 ») convertie en unités
/// mineures entières, sans jamais passer par un nombre flottant. La devise
/// vient du serveur : elle fixe le nombre de décimales admises.
abstract final class AmountInput() {
  static final RegExp _shape = RegExp(r'^\d+(?:[.,]\d+)?$');

  /// Null quand le texte n'est pas un montant valide pour la devise.
  static int? parseMinor(String text, String currency) {
    final cleaned = text.replaceAll(RegExp(r'[\s\u00a0\u202f]'), '');
    if (!_shape.hasMatch(cleaned)) return null;
    final decimals = Formatters.decimalsFor(currency);
    final parts = cleaned.split(RegExp(r'[.,]'));
    final fraction = parts.length > 1 ? parts[1] : '';
    if (fraction.length > decimals) return null;
    final minor = int.tryParse(
      '${parts[0]}${fraction.padRight(decimals, '0')}',
    );
    return minor;
  }

  /// Texte modifiable d'un montant déjà connu (sans symbole ni séparateur de
  /// milliers).
  static String editable(int minor, String currency) {
    final decimals = Formatters.decimalsFor(currency);
    if (decimals == 0) return '$minor';
    final padded = minor.toString().padLeft(decimals + 1, '0');
    final cut = padded.length - decimals;
    return '${padded.substring(0, cut)},${padded.substring(cut)}';
  }
}
