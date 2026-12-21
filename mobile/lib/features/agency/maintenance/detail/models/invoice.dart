import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';

enum InvoiceStatus(final String key, final String label) {
  recorded('recorded', 'Enregistrée'),
  allocated('allocated', 'Imputée'),
  cancelled('cancelled', 'Annulée');

  static InvoiceStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut de facture inconnu : $value'),
  );
}

enum AllocationTarget(final String key, final String label) {
  owner('owner', 'Propriétaire'),
  deposit('deposit', 'Dépôt de garantie');

  static AllocationTarget parse(String value) => values.firstWhere(
    (target) => target.key == value,
    orElse: () => throw FormatException('Cible d’imputation inconnue : $value'),
  );
}

enum PaymentMethod(final String key, final String label) {
  transfer('transfer', 'Virement'),
  cheque('cheque', 'Chèque'),
  cash('cash', 'Espèces'),
  card('card', 'Carte'),
  directDebit('direct_debit', 'Prélèvement');

  static PaymentMethod parse(String value) => values.firstWhere(
    (method) => method.key == value,
    orElse: () => throw FormatException('Mode de règlement inconnu : $value'),
  );
}

class const InvoiceTax({
  required final int ratePcm,
  required final Money base,
  required final Money tax,
}) {
  factory InvoiceTax.fromJson(Map<String, Object?> json, String currency) =>
      InvoiceTax(
        ratePcm: Json.integer(json, 'rate_pcm'),
        base: Money(Json.integer(json, 'base_amount'), currency),
        tax: Money(Json.integer(json, 'tax_amount'), currency),
      );
}

class const InvoiceAllocation({
  required final String id,
  required final AllocationTarget target,
  required final Money share,
  required final int wearBasisPoints,
  required final Money charged,
  final String? basisNote,
  final DateTime? cancelledAt,
}) {
  factory InvoiceAllocation.fromJson(Map<String, Object?> json) =>
      InvoiceAllocation(
        id: Json.string(json, 'id'),
        target: AllocationTarget.parse(Json.string(json, 'target')),
        share: Money.fromJson(json, 'share_amount'),
        wearBasisPoints: Json.integer(json, 'wear_basis_points'),
        charged: Money.fromJson(json, 'charged_amount'),
        basisNote: Json.stringOrNull(json, 'basis_note'),
        cancelledAt: Json.dateOrNull(json, 'cancelled_at'),
      );

  bool get isActive => cancelledAt == null;
}

class const InvoicePayment({
  required final String id,
  required final Money amount,
  required final PaymentMethod method,
  required final DateTime paidOn,
  final String? reference,
  final DateTime? cancelledAt,
}) {
  factory InvoicePayment.fromJson(Map<String, Object?> json) => InvoicePayment(
    id: Json.string(json, 'id'),
    amount: Money.fromJson(json, 'amount'),
    method: PaymentMethod.parse(Json.string(json, 'method')),
    paidOn: Json.day(json, 'paid_on'),
    reference: Json.stringOrNull(json, 'reference'),
    cancelledAt: Json.dateOrNull(json, 'cancelled_at'),
  );

  bool get isActive => cancelledAt == null;
}

class const InterventionInvoice({
  required final String id,
  required final String number,
  required final DateTime invoiceOn,
  required final Money totalNet,
  required final Money totalTax,
  required final Money totalGross,
  required final InvoiceStatus status,
  required final bool exceedsApprovedAmount,
  required final List<InvoiceTax> taxes,
  required final List<InvoiceAllocation> allocations,
  required final List<InvoicePayment> payments,
  final DateTime? dueOn,
}) {
  factory InterventionInvoice.fromJson(Map<String, Object?> json) {
    final gross = Money.fromJson(json, 'total_gross');
    return InterventionInvoice(
      id: Json.string(json, 'id'),
      number: Json.string(json, 'number'),
      invoiceOn: Json.day(json, 'invoice_on'),
      dueOn: json['due_on'] == null ? null : Json.day(json, 'due_on'),
      totalNet: Money.fromJson(json, 'total_net'),
      totalTax: Money.fromJson(json, 'total_tax'),
      totalGross: gross,
      status: InvoiceStatus.parse(Json.string(json, 'status')),
      exceedsApprovedAmount: Json.boolean(json, 'exceeds_approved_amount'),
      taxes: _list(
        json,
        'taxes',
        (e) => InvoiceTax.fromJson(e, gross.currency),
      ),
      allocations: _list(json, 'allocations', InvoiceAllocation.fromJson),
      payments: _list(json, 'payments', InvoicePayment.fromJson),
    );
  }

  static List<T> _list<T>(
    Map<String, Object?> json,
    String key,
    T Function(Map<String, Object?> entry) read,
  ) => json[key] == null
      ? <T>[]
      : [
          for (final entry in Json.list(json[key], key))
            read(Json.object(entry, key)),
        ];

  List<InvoiceAllocation> get activeAllocations => [
    for (final a in allocations)
      if (a.isActive) a,
  ];

  List<InvoicePayment> get activePayments => [
    for (final p in payments)
      if (p.isActive) p,
  ];

  Money get allocated => Money(
    activeAllocations.fold(0, (sum, a) => sum + a.share.minor),
    totalGross.currency,
  );

  Money get paid => Money(
    activePayments.fold(0, (sum, p) => sum + p.amount.minor),
    totalGross.currency,
  );

  Money get toAllocate =>
      Money(totalGross.minor - allocated.minor, totalGross.currency);

  Money get outstanding =>
      Money(totalGross.minor - paid.minor, totalGross.currency);

  bool get isCancelled => status == InvoiceStatus.cancelled;
}
