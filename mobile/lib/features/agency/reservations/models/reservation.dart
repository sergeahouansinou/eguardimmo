import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'reservation_status.dart';

class const ReservationListing({
  required final String ref,
  required final String title,
  final String? city,
}) {
  factory ReservationListing.fromJson(Map<String, Object?> json) =>
      ReservationListing(
        ref: Json.string(json, 'ref'),
        title: Json.string(json, 'title'),
        city: Json.stringOrNull(json, 'city'),
      );
}

class const CancellationRule({
  required final int minDays,
  required final int percent,
}) {
  factory CancellationRule.fromJson(Map<String, Object?> json) =>
      CancellationRule(
        minDays: Json.integer(json, 'min_days'),
        percent: Json.integer(json, 'percent'),
      );
}

class const CancellationInfo({
  required final String policy,
  required final List<CancellationRule> rules,
  required final bool cancellable,
  required final int daysUntilArrival,
  required final int refundPercent,
  required final Money refund,
}) {
  factory CancellationInfo.fromJson(Map<String, Object?> json) =>
      CancellationInfo(
        policy: Json.string(json, 'policy'),
        rules: [
          for (final rule in Json.list(json['rules'], 'rules'))
            CancellationRule.fromJson(Json.object(rule, 'rules')),
        ],
        cancellable: Json.boolean(json, 'cancellable'),
        daysUntilArrival: Json.integer(json, 'days_until_arrival'),
        refundPercent: Json.integer(json, 'refund_percent'),
        refund: Money.fromJson(json, 'refund'),
      );

  CancellationRule? get appliedRule {
    CancellationRule? best;
    for (final rule in rules) {
      if (daysUntilArrival >= rule.minDays &&
          (best == null || rule.minDays > best.minDays)) {
        best = rule;
      }
    }
    return best;
  }
}

class const Reservation({
  required final String id,
  required final String reference,
  required final ReservationStatus status,
  required final ReservationSource source,
  required final String travelerFirstName,
  required final DateTime checkIn,
  required final DateTime checkOut,
  required final int nights,
  required final int guests,
  required final Money nightly,
  required final Money subtotal,
  required final Money serviceFee,
  required final Money total,
  required final String cancellationPolicy,
  required final DateTime createdAt,
  final ReservationListing? listing,
  final int? serviceFeeRate,
  final DateTime? expiresAt,
  final DateTime? confirmedAt,
  final DateTime? cancelledAt,
  final String? cancelReason,
  final Money? refund,
  final CancellationInfo? cancellation,
}) {
  factory Reservation.fromJson(Map<String, Object?> json) {
    final listing = Json.childOrNull(json, 'listing');
    final cancellation = Json.childOrNull(json, 'cancellation');
    return Reservation(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      status: ReservationStatus.parse(Json.string(json, 'status')),
      source: ReservationSource.parse(Json.string(json, 'source')),
      listing: listing == null ? null : ReservationListing.fromJson(listing),
      travelerFirstName: Json.string(
        Json.child(json, 'traveler'),
        'first_name',
      ),
      checkIn: Json.day(json, 'check_in'),
      checkOut: Json.day(json, 'check_out'),
      nights: Json.integer(json, 'nights'),
      guests: Json.integer(json, 'guests'),
      nightly: Money.fromJson(json, 'nightly'),
      subtotal: Money.fromJson(json, 'subtotal'),
      serviceFee: Money.fromJson(json, 'service_fee'),
      serviceFeeRate: Json.integerOrNull(json, 'service_fee_rate'),
      total: Money.fromJson(json, 'total'),
      cancellationPolicy: Json.string(json, 'cancellation_policy'),
      createdAt: Json.date(json, 'created_at'),
      expiresAt: Json.dateOrNull(json, 'expires_at'),
      confirmedAt: Json.dateOrNull(json, 'confirmed_at'),
      cancelledAt: Json.dateOrNull(json, 'cancelled_at'),
      cancelReason: Json.stringOrNull(json, 'cancel_reason'),
      refund: Money.fromJsonOrNull(json, 'refund'),
      cancellation: cancellation == null
          ? null
          : CancellationInfo.fromJson(cancellation),
    );
  }

  String get unitTitle => listing?.title ?? 'Hébergement';

  bool get isPending => status == ReservationStatus.pendingPayment;

  bool get isCancelled => status == ReservationStatus.cancelled;

  bool get canCancel => cancellation?.cancellable ?? false;

  bool spans(DateTime day) => !day.isBefore(checkIn) && day.isBefore(checkOut);

  bool occupies(DateTime day) => status.isLive && spans(day);

  String get cancelReasonLabel => switch (cancelReason) {
    'traveler_cancelled' || 'agency_traveler_request' => 'Demande du voyageur',
    'agency_unit_unavailable' => 'Hébergement indisponible',
    'agency_other' => 'Autre motif',
    'payment_expired' => 'Délai de paiement dépassé',
    _ => 'Autre motif',
  };

  bool get cancelledByTraveler => cancelReason == 'traveler_cancelled';

  bool get isPaid => confirmedAt != null;

  String? get refundNote {
    final amount = refund;
    if (!isCancelled || amount == null || amount.isZero) return null;
    final by = cancelledByTraveler
        ? 'annulation voyageur'
        : 'annulation agence';
    return 'Remboursé ${amount.text} ($by)';
  }
}
