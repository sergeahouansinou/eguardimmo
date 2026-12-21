import '../../../../../core/utils/formatters.dart';
import 'invoice_enums.dart';

/// Ligne saisie d'un brouillon : montants en unités mineures, quantité en
/// millièmes. Ni taux, ni total, ni numéro : le serveur les détermine.
class const DraftLineInput({
  required final String itemTermId,
  required final String description,
  required final int quantityMilli,
  required final int unitPrice,
  required final TaxCategory taxCategory,
  final String? taxRateKey,
}) {
  Map<String, Object?> toJson() => {
    'item_term_id': itemTermId,
    'description': description,
    'quantity_milli': quantityMilli,
    'unit_price': unitPrice,
    'tax_category': taxCategory.key,
    'tax_rate_key': ?taxRateKey,
  };

  @override
  String toString() =>
      '$itemTermId|$description|$quantityMilli|$unitPrice|${taxCategory.key}|'
      '$taxRateKey';
}

class const DraftInput({
  required final String recipientPartyId,
  required final List<DraftLineInput> lines,
  final DateTime? dueOn,
  final DateTime? serviceFrom,
  final DateTime? serviceTo,
  final String? leaseId,
  final String? mandateId,
}) {
  Map<String, Object?> toJson() => {
    'recipient_party_id': recipientPartyId,
    'lease_id': leaseId,
    'mandate_id': mandateId,
    'due_on': dueOn == null ? null : Formatters.isoDate(dueOn!),
    'service_from': serviceFrom == null
        ? null
        : Formatters.isoDate(serviceFrom!),
    'service_to': serviceTo == null ? null : Formatters.isoDate(serviceTo!),
    'lines': [for (final line in lines) line.toJson()],
  };

  String get fingerprint => [
    recipientPartyId,
    leaseId,
    mandateId,
    dueOn == null ? '' : Formatters.isoDate(dueOn!),
    serviceFrom == null ? '' : Formatters.isoDate(serviceFrom!),
    serviceTo == null ? '' : Formatters.isoDate(serviceTo!),
    ...lines,
  ].join('/');
}
