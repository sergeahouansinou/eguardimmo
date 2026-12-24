import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';

abstract final class PlanningFormats() {
  /// « 20 nov. 2026 » : jour sur deux chiffres comme les planches.
  static String day(DateTime date) =>
      DateFormat('dd MMM yyyy', Formatters.locale).format(date);

  /// « Mercredi 18 nov. 2026 ».
  static String longDay(DateTime date) {
    final text = DateFormat('EEEE d MMM yyyy', Formatters.locale).format(date);
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }

  static String period(DateTime start, DateTime end) =>
      start == end ? day(start) : '${day(start)} - ${day(end)}';

  static String absence(int days) =>
      days == 1 ? '1 jour d’absence' : '$days jours d’absence';

  static String reminder(int days) =>
      days == 1 ? '1 jour avant' : '$days jours avant';
}
