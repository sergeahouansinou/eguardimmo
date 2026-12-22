import 'reservation.dart';
import 'reservation_status.dart';

/// Mois du calendrier : grille de lundi à dimanche, séjours par jour.
class const ReservationMonth(final DateTime first) {
  static const firstYear = 2024;
  static const lastYear = 2030;

  factory ReservationMonth.of(DateTime day) =>
      ReservationMonth(DateTime(day.year, day.month));

  ReservationMonth shifted(int months) =>
      ReservationMonth(DateTime(first.year, first.month + months));

  bool get hasPrevious => first.year > firstYear || first.month > 1;

  bool get hasNext => first.year < lastYear || first.month < 12;

  int get daysInMonth => DateTime(first.year, first.month + 1, 0).day;

  int get leadingBlanks => first.weekday - 1;

  int get cellCount => ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

  DateTime day(int number) => DateTime(first.year, first.month, number);

  List<Reservation> staysOn(List<Reservation> all, DateTime day) => [
    for (final r in all)
      if (r.spans(day)) r,
  ];

  List<ReservationStatus> dotsOn(List<Reservation> all, DateTime day) => [
    for (final r in all)
      if (r.occupies(day)) r.status,
  ].take(3).toList();

  int staysInMonth(List<Reservation> all) {
    final next = DateTime(first.year, first.month + 1);
    return all
        .where(
          (r) =>
              r.status.isLive &&
              r.checkIn.isBefore(next) &&
              r.checkOut.isAfter(first),
        )
        .length;
  }

  @override
  bool operator ==(Object other) =>
      other is ReservationMonth && other.first == first;

  @override
  int get hashCode => first.hashCode;
}
