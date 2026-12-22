import 'package:intl/intl.dart';

import '../../../../core/models/money.dart';
import '../../../../core/utils/formatters.dart';

/// Mises en forme des tableaux de rapports : montants sans symbole (l'unité
/// est annoncée au-dessus du tableau), mois abrégés, pourcentages.
abstract final class ReportFormat() {
  static String _capital(String text) =>
      text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

  static String monthName(DateTime date) =>
      _capital(DateFormat.MMM(Formatters.locale).format(date));

  static String monthYear(DateTime date) => '${monthName(date)} ${date.year}';

  static String monthLetters(DateTime date) {
    final name = monthName(date).replaceAll('.', '');
    return name.length <= 3 ? name : name.substring(0, 3);
  }

  static String dayMonth(DateTime date) =>
      DateFormat('d MMM', Formatters.locale).format(date);

  static DateTime monthOf(String month) {
    final parts = month.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  static String plain(Money amount) {
    final decimals = Formatters.decimalsFor(amount.currency);
    return NumberFormat.decimalPatternDigits(
      locale: Formatters.locale,
      decimalDigits: decimals,
    ).format(amount.minor / _pow10(decimals));
  }

  static String unit(String currency) =>
      'Montants en ${NumberFormat.simpleCurrency(locale: Formatters.locale, name: currency).currencySymbol}';

  /// Centièmes de pour cent (`bp`) en « 12,3 % ».
  static String percentBp(int bp) =>
      '${NumberFormat('0.0', Formatters.locale).format(bp / 100)} %';

  static String decimal(double value) =>
      NumberFormat('0.0', Formatters.locale).format(value);

  /// Part de [part] dans [whole], en centièmes de pour cent ; 0 si [whole] est nul.
  static int shareBp(int part, int whole) =>
      whole == 0 ? 0 : part * 10000 ~/ whole;

  static int _pow10(int exponent) {
    var result = 1;
    for (var i = 0; i < exponent; i++) {
      result *= 10;
    }
    return result;
  }
}
