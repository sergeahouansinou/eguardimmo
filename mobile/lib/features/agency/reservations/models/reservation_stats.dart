import '../../../../core/models/money.dart';
import 'reservation.dart';
import 'reservation_status.dart';

class const ReservationStats({
  required final int arrivalsToday,
  required final int departuresToday,
  required final int toPay,
  required final int inStay,
  final Money? monthRevenue,
}) {
  factory ReservationStats.of(List<Reservation> all, DateTime today) {
    var arrivals = 0;
    var departures = 0;
    var toPay = 0;
    var inStay = 0;
    final currencies = {for (final r in all) r.total.currency};
    var revenue = 0;
    for (final r in all) {
      if (r.isPending) toPay++;
      if (r.status == ReservationStatus.confirmed) {
        if (r.checkIn == today) arrivals++;
        if (r.checkOut == today) departures++;
        if (r.occupies(today)) inStay++;
      }
      final counts =
          r.status == ReservationStatus.confirmed ||
          r.status == ReservationStatus.completed;
      if (counts &&
          r.checkIn.year == today.year &&
          r.checkIn.month == today.month) {
        revenue += r.total.minor;
      }
    }
    return ReservationStats(
      arrivalsToday: arrivals,
      departuresToday: departures,
      toPay: toPay,
      inStay: inStay,
      monthRevenue: currencies.length == 1
          ? Money(revenue, currencies.single)
          : null,
    );
  }
}
