/// Lecture de saisies numériques : jamais de double pour l'argent.
abstract final class NumberInput() {
  static int? integer(String text) {
    final cleaned = text.replaceAll(RegExp(r'[\s\u00A0]'), '');
    return cleaned.isEmpty ? null : int.tryParse(cleaned);
  }

  /// Montant saisi (« 1 250,50 ») en unités mineures selon [decimals].
  static int? minor(String text, {required int decimals}) {
    final cleaned = text
        .replaceAll(RegExp(r'[\s\u00A0]'), '')
        .replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d+))?$').firstMatch(cleaned);
    if (match == null) return null;
    final whole = int.parse(match.group(1)!);
    final fraction = match.group(2) ?? '';
    if (fraction.length > decimals) return null;
    final padded = fraction.padRight(decimals, '0');
    return whole * _pow10(decimals) + (padded.isEmpty ? 0 : int.parse(padded));
  }

  static String minorToText(int minor, {required int decimals}) {
    if (decimals == 0) return '$minor';
    final factor = _pow10(decimals);
    final fraction = (minor % factor).toString().padLeft(decimals, '0');
    return '${minor ~/ factor},$fraction';
  }

  static int _pow10(int exponent) {
    var result = 1;
    for (var i = 0; i < exponent; i++) {
      result *= 10;
    }
    return result;
  }
}
