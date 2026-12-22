abstract final class LeaseEndDates() {
  static DateTime day(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Comme Carbon::addMonthsNoOverflow : le 31 janvier + 1 mois = 28 février.
  static DateTime addMonths(DateTime from, int months) {
    final index = from.year * 12 + (from.month - 1) + months;
    final year = index ~/ 12;
    final month = index % 12 + 1;
    final last = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, from.day > last ? last : from.day);
  }

  static DateTime nextDay(DateTime value) =>
      DateTime(value.year, value.month, value.day + 1);

  static DateTime previousDay(DateTime value) =>
      DateTime(value.year, value.month, value.day - 1);

  /// Le serveur stocke la fin du bail le lendemain du dernier jour affiché :
  /// le nouveau terme commence ce lendemain et s'étend de [months] mois.
  static DateTime renewalStart(DateTime currentEnd) => nextDay(currentEnd);

  static DateTime renewalEnd(DateTime currentEnd, int months) =>
      previousDay(addMonths(nextDay(currentEnd), months));

  static bool isWinterMonth(DateTime value) =>
      value.month >= 11 || value.month <= 3;
}
