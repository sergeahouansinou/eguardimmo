import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'rent_enums.dart';

class const PaymentAllocation({
  required final String installmentId,
  required final Money amount,
}) {
  factory PaymentAllocation.fromJson(Map<String, Object?> json) =>
      PaymentAllocation(
        installmentId: Json.string(json, 'installment_id'),
        amount: Money.fromJson(json, 'amount'),
      );
}

class const RentPayment({
  required final String id,
  required final String leaseId,
  required final PaymentStatus status,
  required final PaymentMethod method,
  required final Money amount,
  required final DateTime receivedOn,
  required final String? reference,
  required final String? note,
  required final DateTime? cancelledOn,
  required final String? cancellationReason,
  required final DateTime? recordedAt,
  required final List<PaymentAllocation> allocations,
  required final Money? advance,
  required final Map<String, ReceiptState> receipts,
  required final bool replayed,
}) {
  factory RentPayment.fromJson(Map<String, Object?> json) {
    final allocations = json['allocations'];
    final receipts = json['receipts'];
    return RentPayment(
      id: Json.string(json, 'id'),
      leaseId: Json.string(json, 'lease_id'),
      status: PaymentStatus.parse(Json.string(json, 'status')),
      method: PaymentMethod.parse(Json.string(json, 'method')),
      amount: Money.fromJson(json, 'amount'),
      receivedOn: Json.day(json, 'received_on'),
      reference: Json.stringOrNull(json, 'reference'),
      note: Json.stringOrNull(json, 'note'),
      cancelledOn: json['cancelled_on'] == null
          ? null
          : Json.day(json, 'cancelled_on'),
      cancellationReason: Json.stringOrNull(json, 'cancellation_reason'),
      recordedAt: Json.dateOrNull(json, 'recorded_at'),
      allocations: allocations == null
          ? const []
          : [
              for (final entry in Json.list(allocations, 'imputations'))
                PaymentAllocation.fromJson(Json.object(entry, 'imputation')),
            ],
      advance: Money.fromJsonOrNull(json, 'advance'),
      receipts: receipts == null
          ? const {}
          : {
              for (final entry in Json.object(receipts, 'quittances').entries)
                entry.key: _state(entry.value),
            },
      replayed: json['replayed'] == true,
    );
  }

  static ReceiptState _state(Object? value) {
    if (value is String) return ReceiptState.parse(value);
    throw const FormatException('quittances : texte attendu');
  }

  bool get isCancelled => status == PaymentStatus.cancelled;

  bool get canCancel => !isCancelled && method != PaymentMethod.chargeCredit;
}
