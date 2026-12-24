import 'lease_end_dates.dart';
import 'lease_enums.dart';
import 'lease_summary.dart';

enum AvailabilityPhase() {
  idle,
  checking,
  free,
  busy,
  unknown,
}

class const UnitAvailability(
  final AvailabilityPhase phase, {
  final LeaseSummary? conflict,
}) {
  static const idle = UnitAvailability(AvailabilityPhase.idle);
  static const checking = UnitAvailability(AvailabilityPhase.checking);
  static const free = UnitAvailability(AvailabilityPhase.free);
  static const unknown = UnitAvailability(AvailabilityPhase.unknown);

  bool get isBusy => phase == AvailabilityPhase.busy;

  /// Un bail occupe son lot s'il est signé, ou résilié avec une fin connue ;
  /// l'API expose la fin incluse, la période du nouveau bail est semi-ouverte.
  static UnitAvailability of(
    List<LeaseSummary> leases, {
    required DateTime startsOn,
    required int durationMonths,
  }) {
    final newEnd = LeaseEndDates.addMonths(startsOn, durationMonths);
    for (final lease in leases) {
      if (!_occupies(lease)) continue;
      final end = lease.endDate;
      final overlaps =
          lease.startsOn.isBefore(newEnd) &&
          (end == null || LeaseEndDates.nextDay(end).isAfter(startsOn));
      if (overlaps) {
        return UnitAvailability(AvailabilityPhase.busy, conflict: lease);
      }
    }
    return free;
  }

  static bool _occupies(LeaseSummary lease) =>
      lease.status == LeaseStatus.signed ||
      (lease.status == LeaseStatus.terminated && lease.endDate != null);
}
