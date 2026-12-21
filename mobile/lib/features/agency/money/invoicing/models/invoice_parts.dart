import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'invoice_enums.dart';
import 'quantity.dart';

/// Ligne d'une pièce : prix et net en unités mineures de la devise de la
/// pièce, quantité en millièmes, taux de TVA en cent-millièmes.
class const InvoiceLine({
  required final String id,
  required final int position,
  required final String itemTermId,
  required final String description,
  required final int quantityMilli,
  required final int unitPrice,
  required final int netAmount,
  required final TaxCategory taxCategory,
  required final int taxRatePcm,
  final String? creditedLineId,
}) {
  factory InvoiceLine.fromJson(Map<String, Object?> json) => InvoiceLine(
    id: Json.string(json, 'id'),
    position: Json.integer(json, 'position'),
    itemTermId: Json.string(json, 'item_term_id'),
    description: Json.string(json, 'description'),
    quantityMilli: Json.integer(json, 'quantity_milli'),
    unitPrice: Json.integer(json, 'unit_price'),
    netAmount: Json.integer(json, 'net_amount'),
    taxCategory: TaxCategory.parse(Json.string(json, 'tax_category')),
    taxRatePcm: Json.integer(json, 'tax_rate_pcm'),
    creditedLineId: Json.stringOrNull(json, 'credited_line_id'),
  );

  /// « 2 × 150,00 € · TVA 20 % » : détail sous la désignation.
  String detail(String currency) =>
      '${Milli.formatQuantity(quantityMilli)} × '
      '${Money(unitPrice, currency).text} HT · '
      '${taxCategory.rateText(taxRatePcm)}';
}

/// Taxe agrégée par taux : base et montant calculés par le serveur.
class const InvoiceTax({
  required final TaxCategory category,
  required final int ratePcm,
  required final int baseAmount,
  required final int taxAmount,
}) {
  factory InvoiceTax.fromJson(Map<String, Object?> json) => InvoiceTax(
    category: TaxCategory.parse(Json.string(json, 'category')),
    ratePcm: Json.integer(json, 'rate_pcm'),
    baseAmount: Json.integer(json, 'base_amount'),
    taxAmount: Json.integer(json, 'tax_amount'),
  );

  String get label => category.rateText(ratePcm);
}

class const InvoicePayment({
  required final String id,
  required final String invoiceId,
  required final Money amount,
  required final PaymentMethod method,
  required final DateTime paidOn,
  final String? reference,
  final DateTime? cancelledAt,
  final DateTime? recordedAt,
}) {
  factory InvoicePayment.fromJson(Map<String, Object?> json) => InvoicePayment(
    id: Json.string(json, 'id'),
    invoiceId: Json.string(json, 'invoice_id'),
    amount: Money.fromJson(json, 'amount'),
    method: PaymentMethod.parse(Json.string(json, 'method')),
    paidOn: Json.day(json, 'paid_on'),
    reference: Json.stringOrNull(json, 'reference'),
    cancelledAt: Json.dateOrNull(json, 'cancelled_at'),
    recordedAt: Json.dateOrNull(json, 'recorded_at'),
  );

  bool get isCancelled => cancelledAt != null;

  bool get canCancel => !isCancelled && method != PaymentMethod.ownerAccount;
}
