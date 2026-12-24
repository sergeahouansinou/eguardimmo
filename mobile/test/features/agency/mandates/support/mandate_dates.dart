import 'package:eguardimmo/core/utils/formatters.dart';

DateTime todayAtMidnight() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

String isoToday() => Formatters.isoDate(todayAtMidnight());

/// Même jour trois mois plus tard, ramené au dernier jour du mois d'arrivée.
String isoInThreeMonths() {
  final today = todayAtMidnight();
  final first = DateTime(today.year, today.month + 3);
  final last = DateTime(first.year, first.month + 1, 0).day;
  return Formatters.isoDate(
    DateTime(first.year, first.month, today.day > last ? last : today.day),
  );
}

/// Fin d'un mandat de douze mois commencé aujourd'hui : veille du même jour un an plus tard.
String isoLastDayOfTwelveMonths() {
  final today = todayAtMidnight();
  final first = DateTime(today.year + 1, today.month);
  final last = DateTime(first.year, first.month + 1, 0).day;
  final anniversary = DateTime(
    first.year,
    first.month,
    today.day > last ? last : today.day,
  );
  return Formatters.isoDate(anniversary.subtract(const Duration(days: 1)));
}
