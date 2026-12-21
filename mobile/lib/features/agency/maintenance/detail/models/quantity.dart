/// Quantité d'une ligne de devis : le serveur la veut en millièmes
/// (2,5 → 2500), saisie et affichée en décimal sans passer par un flottant.
abstract final class Quantity() {
  static const maxMilli = 1000000000;
  static final RegExp _shape = RegExp(r'^\d+(?:[.,]\d{1,3})?$');

  static int? parseMilli(String text) {
    final cleaned = text.trim().replaceAll(RegExp(r'\s'), '');
    if (!_shape.hasMatch(cleaned)) return null;
    final parts = cleaned.split(RegExp(r'[.,]'));
    final milli = int.tryParse(
      '${parts[0]}${(parts.length > 1 ? parts[1] : '').padRight(3, '0')}',
    );
    return milli == null || milli < 1 || milli > maxMilli ? null : milli;
  }

  static String format(int milli) {
    final whole = milli ~/ 1000;
    final fraction = (milli % 1000).toString().padLeft(3, '0');
    final trimmed = fraction.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.isEmpty ? '$whole' : '$whole,$trimmed';
  }
}
