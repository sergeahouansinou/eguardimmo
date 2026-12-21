import '../../../../../core/utils/formatters.dart';
import 'invoice.dart';
import 'quote_line.dart';
import 'visit.dart';

class const VisitCommand({
  required final DateTime scheduledOn,
  required final VisitSlot slot,
  final bool presenceRequired = false,
  final String contactName = '',
  final String contactPhone = '',
}) {
  Map<String, Object?> toJson() => {
    'scheduled_on': Formatters.isoDate(scheduledOn),
    'slot': slot.key,
    'presence_required': presenceRequired,
    'contact_name': contactName.isEmpty ? null : contactName,
    'contact_phone': contactPhone.isEmpty ? null : contactPhone,
  };

  String get fingerprint =>
      '${Formatters.isoDate(scheduledOn)}|${slot.key}|$presenceRequired|$contactName|$contactPhone';
}

class const QuoteLineDraft({
  required final String label,
  required final int quantityMilli,
  required final int unitPrice,
  required final String taxRateKey,
  required final int taxRatePcm,
  final String unit = '',
}) {
  Map<String, Object?> toJson() => {
    'label': label,
    'quantity_milli': quantityMilli,
    'unit': unit.isEmpty ? null : unit,
    'unit_price': unitPrice,
    'tax_rate_key': taxRateKey,
  };

  /// Arrondi au plus proche : indicatif, le serveur recalcule le total.
  int get net => (quantityMilli * unitPrice + 500) ~/ 1000;
}

class const QuoteTotals({required final int net, required final int tax}) {
  factory QuoteTotals.of(List<QuoteLineDraft> lines) {
    final byRate = <int, int>{};
    for (final line in lines) {
      byRate[line.taxRatePcm] = (byRate[line.taxRatePcm] ?? 0) + line.net;
    }
    var net = 0;
    var tax = 0;
    byRate.forEach((rate, base) {
      net += base;
      tax += (base * rate + 50000) ~/ 100000;
    });
    return QuoteTotals(net: net, tax: tax);
  }

  int get gross => net + tax;
}

class const QuoteDraft({
  required final String reference,
  required final QuoteKind kind,
  required final DateTime issuedOn,
  required final String fileId,
  required final List<QuoteLineDraft> lines,
  final DateTime? validUntil,
  final DateTime? proposedOn,
  final String message = '',
}) {
  QuoteDraft withFile(String id) => QuoteDraft(
    reference: reference,
    kind: kind,
    issuedOn: issuedOn,
    fileId: id,
    lines: lines,
    validUntil: validUntil,
    proposedOn: proposedOn,
    message: message,
  );

  Map<String, Object?> toJson() => {
    'reference': reference,
    'kind': kind.key,
    'issued_on': Formatters.isoDate(issuedOn),
    'valid_until': validUntil == null ? null : Formatters.isoDate(validUntil!),
    'proposed_on': proposedOn == null ? null : Formatters.isoDate(proposedOn!),
    'message': message.isEmpty ? null : message,
    'file_id': fileId,
    'lines': [for (final line in lines) line.toJson()],
  };
}

class const InvoiceTaxDraft({
  required final String taxRateKey,
  required final int base,
  required final int tax,
}) {
  Map<String, Object?> toJson() => {
    'tax_rate_key': taxRateKey,
    'base': base,
    'tax': tax,
  };
}

class const InvoiceDraft({
  required final String number,
  required final DateTime invoiceOn,
  required final String fileId,
  required final List<InvoiceTaxDraft> taxes,
  final DateTime? dueOn,
}) {
  InvoiceDraft withFile(String id) => InvoiceDraft(
    number: number,
    invoiceOn: invoiceOn,
    fileId: id,
    taxes: taxes,
    dueOn: dueOn,
  );

  Map<String, Object?> toJson(String idempotencyKey) => {
    'number': number,
    'invoice_on': Formatters.isoDate(invoiceOn),
    'due_on': dueOn == null ? null : Formatters.isoDate(dueOn!),
    'file_id': fileId,
    'taxes': [for (final tax in taxes) tax.toJson()],
    'idempotency_key': idempotencyKey,
  };
}

class const AllocationCommand({
  required final AllocationTarget target,
  required final int share,
  final int wearBasisPoints = 0,
  final String note = '',
}) {
  Map<String, Object?> toJson(String idempotencyKey) => {
    'target': target.key,
    'share_amount': share,
    'wear_basis_points': wearBasisPoints,
    'basis_note': note.isEmpty ? null : note,
    'idempotency_key': idempotencyKey,
  };

  String get fingerprint => '${target.key}|$share|$wearBasisPoints|$note';
}

class const PaymentCommand({
  required final int amount,
  required final PaymentMethod method,
  required final DateTime paidOn,
  final String reference = '',
  final bool ownFundsAdvance = false,
}) {
  Map<String, Object?> toJson(String idempotencyKey) => {
    'amount': amount,
    'method': method.key,
    'paid_on': Formatters.isoDate(paidOn),
    'reference': reference.isEmpty ? null : reference,
    'own_funds_advance': ownFundsAdvance,
    'idempotency_key': idempotencyKey,
  };

  String get fingerprint =>
      '$amount|${method.key}|${Formatters.isoDate(paidOn)}|$reference|$ownFundsAdvance';
}

enum UploadKind(final String key) {
  photoBefore('photo_before'),
  photoAfter('photo_after'),
  quote('quote'),
  invoice('invoice'),
  report('report'),
  proof('proof'),
  other('other'),
}
