/// Quantités en millièmes d'unité et taux en cent-millièmes : des entiers,
/// jamais de double. Même arithmétique que le serveur.
abstract final class Milli() {
  static const maxQuantity = 1000000000;

  static final RegExp _quantity = RegExp(r'^(\d{1,7})(?:[.,](\d{1,3}))?$');

  /// « 1,5 » → 1500 ; null si la saisie est vide, invalide ou hors bornes.
  static int? parseQuantity(String text) {
    final match = _quantity.firstMatch(text.replaceAll(RegExp(r'\s'), ''));
    if (match == null) return null;
    final fraction = (match.group(2) ?? '').padRight(3, '0');
    final milli = int.parse(match.group(1)!) * 1000 + int.parse(fraction);
    return milli < 1 || milli > maxQuantity ? null : milli;
  }

  /// 1500 → « 1,5 » ; 2000 → « 2 ».
  static String formatQuantity(int milli) => _decimal(milli, 1000, 3);

  /// 20000 → « 20 » ; 5500 → « 5,5 » (cent-millièmes : 1 000 = 1 %).
  static String formatRate(int ratePcm) => _decimal(ratePcm, 1000, 3);

  /// Net d'une ligne : prix unitaire × quantité ÷ 1 000, arrondi au demi
  /// supérieur, calculé en grands entiers (aucun dépassement possible).
  static int lineNet(int unitPriceMinor, int quantityMilli) =>
      ((BigInt.from(unitPriceMinor) * BigInt.from(quantityMilli) +
                  BigInt.from(500)) ~/
              BigInt.from(1000))
          .toInt();

  static String _decimal(int value, int factor, int digits) {
    final whole = value ~/ factor;
    final fraction = (value % factor)
        .toString()
        .padLeft(digits, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return fraction.isEmpty ? '$whole' : '$whole,$fraction';
  }
}
