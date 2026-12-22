class const ReservationTextHints({
  final DateTime? checkIn,
  final DateTime? checkOut,
  final int? guests,
}) {
  int get found =>
      (checkIn == null ? 0 : 1) +
      (checkOut == null ? 0 : 1) +
      (guests == null ? 0 : 1);
}

/// Dates et nombre de voyageurs repérés dans un message collé.
abstract final class ReservationTextParser() {
  static final RegExp _iso = RegExp(r'(?<!\d)(\d{4})-(\d{2})-(\d{2})(?!\d)');
  static final RegExp _fr = RegExp(r'(?<!\d)(\d{1,2})/(\d{1,2})/(\d{4})(?!\d)');
  static final RegExp _guests = RegExp(
    r'(?<!\d)(\d{1,2})\s*(?:voyageurs?|personnes?|adultes?)',
    caseSensitive: false,
  );

  static ReservationTextHints parse(String text) {
    final dates = <DateTime>[];
    for (final match in [..._iso.allMatches(text), ..._fr.allMatches(text)]) {
      final iso = match.pattern == _iso;
      final year = int.parse(match.group(iso ? 1 : 3)!);
      final month = int.parse(match.group(2)!);
      final day = int.parse(match.group(iso ? 3 : 1)!);
      final date = DateTime(year, month, day);
      if (date.month == month && date.day == day) dates.add(date);
    }
    dates.sort();
    final guests = int.tryParse(_guests.firstMatch(text)?.group(1) ?? '');
    return ReservationTextHints(
      checkIn: dates.isEmpty ? null : dates.first,
      checkOut: dates.length > 1 ? dates[1] : null,
      guests: guests != null && guests >= 1 ? guests : null,
    );
  }

  /// Vendredi de la semaine en cours (aujourd'hui s'il l'est déjà) et dimanche.
  static (DateTime, DateTime) weekend(DateTime today) {
    final ahead = (DateTime.friday - today.weekday + 7) % 7;
    final friday = DateTime(today.year, today.month, today.day + ahead);
    return (friday, DateTime(friday.year, friday.month, friday.day + 2));
  }
}
