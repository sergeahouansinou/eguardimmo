import '../../../../core/utils/formatters.dart';

/// Saisie d'un montant en unités mineures entières : jamais de double. Le
/// séparateur décimal (virgule ou point) n'est accepté que si la devise a des
/// décimales ; les espaces, y compris insécables, sont ignorés.
abstract final class AmountParser() {
  static int? parse(String text, {required String currency}) {
    final decimals = Formatters.decimalsFor(currency);
    final cleaned = text.replaceAll(RegExp(r'[\s\u00a0\u202f]'), '');
    final pattern = decimals == 0
        ? RegExp(r'^(\d{1,12})$')
        : RegExp('^(\\d{1,12})(?:[.,](\\d{1,$decimals}))?\$');
    final match = pattern.firstMatch(cleaned);
    if (match == null) return null;
    final whole = int.parse(match.group(1)!);
    final fraction = decimals == 0 ? '' : (match.group(2) ?? '');
    final padded = fraction.padRight(decimals, '0');
    final factor = _pow10(decimals);
    return whole * factor + (decimals == 0 ? 0 : int.parse(padded));
  }

  static int? parseSigned(String text, {required String currency}) {
    final trimmed = text.trim();
    if (!trimmed.startsWith('-')) return parse(trimmed, currency: currency);
    final minor = parse(trimmed.substring(1), currency: currency);
    return minor == null ? null : -minor;
  }

  /// Texte réaffichable dans le champ : « 1250,5 » pour 125050 centimes.
  static String format(int minor, {required String currency}) {
    final decimals = Formatters.decimalsFor(currency);
    if (decimals == 0) return '$minor';
    final factor = _pow10(decimals);
    final whole = minor ~/ factor;
    final fraction = (minor % factor).toString().padLeft(decimals, '0');
    return '$whole,$fraction';
  }

  static int _pow10(int exponent) {
    var result = 1;
    for (var i = 0; i < exponent; i++) {
      result *= 10;
    }
    return result;
  }
}
