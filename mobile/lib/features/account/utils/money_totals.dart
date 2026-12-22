import '../../../core/models/money.dart';

abstract final class MoneyTotals() {
  /// Somme par devise, jamais mélangées : « 1 386,00 € » ou
  /// « 820,00 € · 120 000 FCFA ». Sans montant, zéro dans [fallbackCurrency].
  static String text(
    Iterable<Money> amounts, {
    required String fallbackCurrency,
  }) {
    final byCurrency = <String, int>{};
    for (final amount in amounts) {
      byCurrency.update(
        amount.currency,
        (sum) => sum + amount.minor,
        ifAbsent: () => amount.minor,
      );
    }
    if (byCurrency.isEmpty) byCurrency[fallbackCurrency] = 0;
    return [
      for (final MapEntry(:key, :value) in byCurrency.entries)
        Money(value, key).text,
    ].join(' · ');
  }
}
