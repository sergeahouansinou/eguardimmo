import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

class const ReservationQuote({
  required final int nights,
  required final Money nightly,
  required final Money subtotal,
  required final Money serviceFee,
  required final Money total,
  required final String cancellationPolicy,
  required final bool available,
  final int? serviceFeeRate,
  final String? conflictReference,
}) {
  factory ReservationQuote.fromJson(Map<String, Object?> json) =>
      ReservationQuote(
        nights: Json.integer(json, 'nights'),
        nightly: Money.fromJson(json, 'nightly'),
        subtotal: Money.fromJson(json, 'subtotal'),
        serviceFee: Money.fromJson(json, 'service_fee'),
        total: Money.fromJson(json, 'total'),
        cancellationPolicy: Json.string(json, 'cancellation_policy'),
        available: Json.boolean(json, 'available'),
        serviceFeeRate: Json.integerOrNull(json, 'service_fee_rate'),
        conflictReference: Json.stringOrNull(json, 'conflict_reference'),
      );
}
