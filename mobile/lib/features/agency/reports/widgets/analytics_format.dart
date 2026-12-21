import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';

/// Présentation des points de base (centièmes de pour cent) : calcul en
/// entiers, arrondi au dixième, jamais de flottant stocké.
abstract final class AnalyticsFormat() {
  static String percent(int basisPoints) {
    final tenths = (basisPoints.abs() + 5) ~/ 10;
    final sign = basisPoints < 0 ? '−' : '';
    return '$sign${tenths ~/ 10},${tenths % 10} %';
  }

  static String signedPercent(int basisPoints) {
    final text = percent(basisPoints);
    return basisPoints < 0 || text == '0,0 %' ? text : '+$text';
  }

  static String monthShort(DateTime month) {
    final text = DateFormat('MMM', Formatters.locale).format(month);
    return text.replaceAll('.', '');
  }

  static String monthLetter(DateTime month) =>
      DateFormat('MMMM', Formatters.locale).format(month)[0].toUpperCase();

  static String days(int count) => count == 1 ? '1 jour' : '$count jours';

  static String lots(int count) => count == 1 ? '1 lot' : '$count lots';
}
