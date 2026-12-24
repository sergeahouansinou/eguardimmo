import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'rent_enums.dart';

class const InstallmentLine({
  required final String id,
  required final String label,
  required final DateTime from,
  required final DateTime to,
  required final Money amount,
  required final Money vat,
}) {
  factory InstallmentLine.fromJson(Map<String, Object?> json) =>
      InstallmentLine(
        id: Json.string(json, 'id'),
        label: Json.string(json, 'label'),
        from: Json.day(json, 'from'),
        to: Json.day(json, 'to'),
        amount: Money.fromJson(json, 'amount'),
        vat: Money.fromJson(json, 'vat_amount'),
      );
}

class const DocumentRef({
  required final String id,
  required final String number,
  required final DateTime issuedOn,
}) {
  factory DocumentRef.fromJson(Map<String, Object?> json) => DocumentRef(
    id: Json.string(json, 'id'),
    number: Json.string(json, 'number'),
    issuedOn: Json.day(json, 'issued_on'),
  );

  static DocumentRef? fromJsonOrNull(Map<String, Object?> json, String key) {
    final child = Json.childOrNull(json, key);
    return child == null ? null : DocumentRef.fromJson(child);
  }
}

class const Installment({
  required final String id,
  required final String leaseId,
  required final String? leaseReference,
  required final String? partyId,
  required final DateTime periodStart,
  required final DateTime periodEnd,
  required final DateTime dueDate,
  required final InstallmentStatus status,
  required final bool isOverdue,
  required final Money rent,
  required final Money charges,
  required final Money vat,
  required final Money total,
  required final Money? outstanding,
  required final DateTime? issuedOn,
  required final DateTime? cancelledOn,
  required final String? cancellationReason,
  required final DocumentRef? notice,
  required final DocumentRef? receipt,
  required final ReceiptState receiptState,
  required final List<InstallmentLine> lines,
}) {
  factory Installment.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final period = Json.child(json, 'period');
    final amounts = Json.child(json, 'amounts');
    final lines = json['lines'];
    return Installment(
      id: Json.string(json, 'id'),
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.stringOrNull(lease, 'reference'),
      partyId: Json.stringOrNull(json, 'party_id'),
      periodStart: Json.day(period, 'start'),
      periodEnd: Json.day(period, 'end'),
      dueDate: Json.day(json, 'due_date'),
      status: InstallmentStatus.parse(Json.string(json, 'status')),
      isOverdue: Json.boolean(json, 'is_overdue'),
      rent: Money.fromJson(amounts, 'rent'),
      charges: Money.fromJson(amounts, 'charges'),
      vat: Money.fromJson(amounts, 'vat'),
      total: Money.fromJson(amounts, 'total'),
      outstanding: Money.fromJsonOrNull(json, 'outstanding'),
      issuedOn: json['issued_on'] == null ? null : Json.day(json, 'issued_on'),
      cancelledOn: json['cancelled_on'] == null
          ? null
          : Json.day(json, 'cancelled_on'),
      cancellationReason: Json.stringOrNull(json, 'cancellation_reason'),
      notice: DocumentRef.fromJsonOrNull(json, 'notice'),
      receipt: DocumentRef.fromJsonOrNull(json, 'receipt'),
      receiptState: ReceiptState.parse(Json.string(json, 'receipt_state')),
      lines: lines == null
          ? const []
          : [
              for (final line in Json.list(lines, 'lignes'))
                InstallmentLine.fromJson(Json.object(line, 'ligne')),
            ],
    );
  }

  bool get isAdjustment => periodStart == periodEnd;

  Money? get paidAmount => outstanding == null
      ? null
      : Money(total.minor - outstanding!.minor, total.currency);

  bool get canIssueNotice => status == InstallmentStatus.upcoming;

  bool get canCancel =>
      status != InstallmentStatus.cancelled && status != InstallmentStatus.paid;

  bool get canRecordPayment => status.isOpen;
}
