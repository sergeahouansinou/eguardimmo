import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'invoice_enums.dart';
import 'invoice_parts.dart';

/// Pièce complète (`GET /invoices/{id}` ou réponse d'écriture) : facture,
/// brouillon ou avoir. Les relations absentes de la réponse (liste, envoi)
/// restent vides ; l'écran relit toujours la pièce après une écriture.
class const InvoiceDetail({
  required final String id,
  required final InvoiceKind kind,
  required final InvoiceStatus status,
  required final String recipientPartyId,
  required final String currency,
  required final Money totalNet,
  required final Money totalTax,
  required final Money totalGross,
  required final int lockVersion,
  final String? number,
  final String? creditedInvoiceId,
  final DateTime? issuedOn,
  final DateTime? dueOn,
  final DateTime? serviceFrom,
  final DateTime? serviceTo,
  final String? leaseId,
  final String? mandateId,
  final Money? outstanding,
  final String? creditReason,
  final DateTime? overdueFlaggedAt,
  final DateTime? sentAt,
  final DateTime? createdAt,
  final List<InvoiceLine> lines = const [],
  final List<InvoiceTax> taxes = const [],
  final List<InvoicePayment> payments = const [],
}) {
  factory InvoiceDetail.fromJson(Map<String, Object?> json) => InvoiceDetail(
    id: Json.string(json, 'id'),
    kind: InvoiceKind.parse(Json.string(json, 'kind')),
    status: InvoiceStatus.parse(Json.string(json, 'status')),
    number: Json.stringOrNull(json, 'number'),
    creditedInvoiceId: Json.stringOrNull(json, 'credited_invoice_id'),
    issuedOn: json['issued_on'] == null ? null : Json.day(json, 'issued_on'),
    dueOn: json['due_on'] == null ? null : Json.day(json, 'due_on'),
    serviceFrom: json['service_from'] == null
        ? null
        : Json.day(json, 'service_from'),
    serviceTo: json['service_to'] == null ? null : Json.day(json, 'service_to'),
    recipientPartyId: Json.string(json, 'recipient_party_id'),
    leaseId: Json.stringOrNull(json, 'lease_id'),
    mandateId: Json.stringOrNull(json, 'mandate_id'),
    currency: Json.string(json, 'currency'),
    totalNet: Money.fromJson(json, 'total_net'),
    totalTax: Money.fromJson(json, 'total_tax'),
    totalGross: Money.fromJson(json, 'total_gross'),
    outstanding: Money.fromJsonOrNull(json, 'outstanding'),
    creditReason: Json.stringOrNull(json, 'credit_reason'),
    lockVersion: Json.integer(json, 'lock_version'),
    overdueFlaggedAt: Json.dateOrNull(json, 'overdue_flagged_at'),
    sentAt: Json.dateOrNull(json, 'sent_at'),
    createdAt: Json.dateOrNull(json, 'created_at'),
    lines: _list(json, 'lines', InvoiceLine.fromJson),
    taxes: _list(json, 'taxes', InvoiceTax.fromJson),
    payments: _list(json, 'payments', InvoicePayment.fromJson),
  );

  static List<T> _list<T>(
    Map<String, Object?> json,
    String key,
    T Function(Map<String, Object?> entry) read,
  ) => json[key] == null
      ? const []
      : [
          for (final entry in Json.list(json[key], key))
            read(Json.object(entry, key)),
        ];

  bool get isDraft => status == InvoiceStatus.draft;

  bool get isCreditNote => kind == InvoiceKind.creditNote;

  String get title => number ?? (isDraft ? 'Brouillon' : kind.label);

  bool get canEdit => isDraft && !isCreditNote;

  bool get canSend => status.isEmitted;

  bool get canRecordPayment =>
      !isCreditNote && status.isOpen && (outstanding?.minor ?? 0) > 0;

  bool get canCredit =>
      !isCreditNote && status.isCreditable && (outstanding?.minor ?? 0) > 0;

  List<InvoicePayment> get activePayments => [
    for (final payment in payments)
      if (!payment.isCancelled) payment,
  ];

  Money received() => Money(
    activePayments.fold(0, (sum, payment) => sum + payment.amount.minor),
    currency,
  );
}
