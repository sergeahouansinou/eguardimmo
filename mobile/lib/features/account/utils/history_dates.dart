import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';

abstract final class HistoryDates() {
  static const _months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  /// « 5 – 8 déc. 2026 », « 28 nov. – 2 déc. 2026 » ; les deux années quand
  /// elles diffèrent.
  static String range(DateTime start, DateTime end) {
    final from = '${start.day} ${_months[start.month - 1]}';
    final to = '${end.day} ${_months[end.month - 1]}';
    if (start.year != end.year) {
      return '$from ${start.year} – $to ${end.year}';
    }
    final sameMonth = start.month == end.month;
    return '${sameMonth ? '${start.day}' : from} – $to ${end.year}';
  }

  /// « 23 nov. 2026 à 18 h 00 », à l'heure de l'appareil.
  static String deadline(DateTime value) => DateFormat(
    "d MMM yyyy 'à' HH 'h' mm",
    Formatters.locale,
  ).format(value.toLocal());

  /// « de novembre 2026 », « d’octobre 2026 » : « de » s'élide devant une
  /// voyelle.
  static String ofMonth(DateTime value) {
    final month = DateFormat.MMMM(Formatters.locale).format(value);
    final elide = 'aeiouyâéèêîôû'.contains(month[0]);
    return '${elide ? 'd’' : 'de '}$month ${value.year}';
  }

  /// « novembre 2026 », en minuscules.
  static String monthYear(DateTime value) =>
      '${DateFormat.MMMM(Formatters.locale).format(value)} ${value.year}';

  static String nights(int count) => '$count ${count > 1 ? 'nuits' : 'nuit'}';

  static String reservations(int count) =>
      '$count ${count > 1 ? 'réservations' : 'réservation'}';

  static String guests(int count) =>
      '$count ${count > 1 ? 'voyageurs' : 'voyageur'}';
}
