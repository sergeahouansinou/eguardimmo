import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';

/// Dates courtes des maquettes : « 5 nov. », « 1 oct. 2025 ».
abstract final class SpDates() {
  static String dayMonth(DateTime date) =>
      DateFormat.MMMd(Formatters.locale).format(date);

  static String full(DateTime date) =>
      DateFormat.yMMMd(Formatters.locale).format(date);

  static String monthYear(DateTime date) => Formatters.monthYear(date);

  static String monthName(DateTime date) {
    final text = DateFormat.MMMM(Formatters.locale).format(date);
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }
}
