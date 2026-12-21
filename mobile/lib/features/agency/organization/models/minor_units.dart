import '../../../../core/utils/formatters.dart';

/// Saisie d'un montant en unités majeures (« 10 000,50 ») convertie en unités
/// mineures sans passer par un flottant. Le FCFA n'a pas de décimales.
abstract final class MinorUnits() {
  static const maxAmount = 100000000000000;
  static final RegExp _spaces = RegExp(r'[\s\u00A0\u202F]');

  /// Null quand le texte n'est pas un montant valide pour la devise.
  static int? parse(String text, {required String currency}) {
    final decimals = Formatters.decimalsFor(currency);
    final cleaned = text.replaceAll(_spaces, '').replaceAll(',', '.');
    final pattern = decimals == 0
        ? RegExp(r'^\d{1,15}$')
        : RegExp('^\\d{1,15}(\\.\\d{1,$decimals})?\$');
    if (!pattern.hasMatch(cleaned)) return null;
    final parts = cleaned.split('.');
    final fraction = (parts.length == 2 ? parts[1] : '').padRight(
      decimals,
      '0',
    );
    final amount = int.parse('${parts[0]}$fraction');
    return amount > maxAmount ? null : amount;
  }

  /// Texte à replacer dans le champ de saisie : « 10000 » ou « 10000,50 ».
  static String edit(int minorUnits, {required String currency}) {
    final decimals = Formatters.decimalsFor(currency);
    if (decimals == 0) return '$minorUnits';
    final digits = minorUnits.toString().padLeft(decimals + 1, '0');
    final cut = digits.length - decimals;
    final fraction = digits.substring(cut);
    return fraction.replaceAll('0', '').isEmpty
        ? digits.substring(0, cut)
        : '${digits.substring(0, cut)},$fraction';
  }
}
