/// Taux saisi en pourcentage (« 8 », « 7,5 », « 7.25 ») converti en points
/// de base entiers, sans flottant : 8 % = 800.
abstract final class PercentParser() {
  static int? toBasisPoints(String text) {
    final cleaned = text.replaceAll(RegExp(r'[\s\u00a0\u202f%]'), '');
    final match = RegExp(r'^(\d{1,3})(?:[.,](\d{1,2}))?$').firstMatch(cleaned);
    if (match == null) return null;
    final fraction = (match.group(2) ?? '').padRight(2, '0');
    final basisPoints = int.parse(match.group(1)!) * 100 + int.parse(fraction);
    return basisPoints > 10000 ? null : basisPoints;
  }

  static String format(int basisPoints) {
    final whole = basisPoints ~/ 100;
    final fraction = (basisPoints % 100).toString().padLeft(2, '0');
    return fraction == '00' ? '$whole' : '$whole,$fraction';
  }
}
