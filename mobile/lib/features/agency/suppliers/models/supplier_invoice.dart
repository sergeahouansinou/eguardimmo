import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

enum SupplierInvoiceStatus(final String key, final String label) {
  recorded('recorded', 'Enregistrée'),
  allocated('allocated', 'Imputée'),
  cancelled('cancelled', 'Annulée');

  static SupplierInvoiceStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut de facture inconnu : $value'),
  );
}

/// Facture fournisseur lue dans la fiche de son intervention.
class const SupplierInvoice({
  required final String id,
  required final String number,
  required final DateTime invoiceOn,
  required final Money total,
  required final SupplierInvoiceStatus status,
  required final bool exceedsApproved,
  required final String interventionId,
  required final String interventionReference,
  final DateTime? dueOn,
}) {
  static List<SupplierInvoice> fromIntervention(Map<String, Object?> json) {
    final interventionId = Json.string(json, 'id');
    final reference = Json.string(json, 'reference');
    return [
      for (final entry in Json.list(json['invoices'], 'invoices'))
        SupplierInvoice._read(
          Json.object(entry, 'facture'),
          interventionId,
          reference,
        ),
    ];
  }

  factory SupplierInvoice._read(
    Map<String, Object?> json,
    String interventionId,
    String reference,
  ) => SupplierInvoice(
    id: Json.string(json, 'id'),
    number: Json.string(json, 'number'),
    invoiceOn: Json.day(json, 'invoice_on'),
    dueOn: json['due_on'] == null ? null : Json.day(json, 'due_on'),
    total: Money.fromJson(json, 'total_gross'),
    status: SupplierInvoiceStatus.parse(Json.string(json, 'status')),
    exceedsApproved: Json.boolean(json, 'exceeds_approved_amount'),
    interventionId: interventionId,
    interventionReference: reference,
  );
}

/// Factures d'un prestataire : celles des interventions examinées, avec ce
/// qui n'a pas pu être lu et ce qui n'a pas été examiné.
class const SupplierInvoices({
  required final List<SupplierInvoice> invoices,
  required final int examined,
  required final int unreadable,
  required final int notExamined,
}) {
  Money? get totalBilled {
    final live = invoices.where(
      (invoice) => invoice.status != SupplierInvoiceStatus.cancelled,
    );
    final currencies = live.map((invoice) => invoice.total.currency).toSet();
    if (currencies.length != 1) return null;
    return live.map((invoice) => invoice.total).reduce((a, b) => a + b);
  }
}
