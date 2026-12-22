import 'reservation.dart';
import 'reservation_status.dart';

class const ReservationFilter({
  final ReservationStatus? status,
  final String? unitRef,
  final String query = '',
}) {
  static const statusOptions = <ReservationStatus?>[
    null,
    ReservationStatus.pendingPayment,
    ReservationStatus.confirmed,
    ReservationStatus.completed,
    ReservationStatus.cancelled,
  ];

  static String statusLabel(ReservationStatus? status) =>
      status?.label ?? 'Tout';

  static String statusOptionLabel(ReservationStatus? status) =>
      switch (status) {
        null => 'Tout',
        ReservationStatus.pendingPayment => 'En attente',
        final other => other.label,
      };

  bool get hasUnit => unitRef != null;

  ReservationFilter copyWith({
    Object? status = _keep,
    Object? unitRef = _keep,
    String? query,
  }) => ReservationFilter(
    status: identical(status, _keep)
        ? this.status
        : status as ReservationStatus?,
    unitRef: identical(unitRef, _keep) ? this.unitRef : unitRef as String?,
    query: query ?? this.query,
  );

  bool matches(Reservation r) {
    if (status != null && r.status != status) return false;
    if (unitRef != null && r.listing?.ref != unitRef) return false;
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final haystack =
        '${r.travelerFirstName} ${r.reference} ${r.unitTitle} ${r.listing?.city ?? ''}'
            .toLowerCase();
    return haystack.contains(needle);
  }

  List<Reservation> apply(List<Reservation> all) => [
    for (final r in all)
      if (matches(r)) r,
  ];

  static const Object _keep = Object();

  @override
  bool operator ==(Object other) =>
      other is ReservationFilter &&
      other.status == status &&
      other.unitRef == unitRef &&
      other.query == query;

  @override
  int get hashCode => Object.hash(status, unitRef, query);
}
