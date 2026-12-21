import '../../../../../core/models/money.dart';
import 'rent_enums.dart';

class const NewPayment({
  required final String leaseId,
  required final int amountMinor,
  required final PaymentMethod method,
  required final String receivedOn,
  final String? reference,
  final String? note,
}) {
  String get fingerprint =>
      '$leaseId|$amountMinor|${method.key}|$receivedOn|$reference|$note';

  Map<String, Object?> body(String idempotencyKey) => {
    'lease_id': leaseId,
    'amount': amountMinor,
    'method': method.key,
    'received_on': receivedOn,
    if (reference != null && reference!.isNotEmpty) 'reference': reference,
    if (note != null && note!.isNotEmpty) 'note': note,
    'idempotency_key': idempotencyKey,
  };
}

class const RefundCommand({
  required final String leaseId,
  required final int amountMinor,
  final String? refundedOn,
  final String? reference,
}) {
  String get fingerprint => '$leaseId|$amountMinor|$refundedOn|$reference';

  Map<String, Object?> get body => {
    'amount': amountMinor,
    'refunded_on': ?refundedOn,
    if (reference != null && reference!.isNotEmpty) 'reference': reference,
  };
}

class const RefundResult({
  required final String id,
  required final int slices,
  required final bool replayed,
}) {}

class const PaymentTarget({
  required final String leaseId,
  final String? context,
  final Money? suggested,
}) {}
