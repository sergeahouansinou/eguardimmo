import '../../../../../core/utils/json_reader.dart';

enum QuoteKind(final String key, final String label) {
  initial('initial', 'Devis initial'),
  supplement('supplement', 'Avenant');

  static QuoteKind parse(String value) => values.firstWhere(
    (kind) => kind.key == value,
    orElse: () => throw FormatException('Type de devis inconnu : $value'),
  );
}

/// Ligne d'un devis : quantité en millièmes, montants HT en unités mineures.
class const QuoteLine({
  required final int position,
  required final String label,
  required final int quantityMilli,
  required final int unitPrice,
  required final int netAmount,
  required final int taxRatePcm,
  final String? unit,
}) {
  factory QuoteLine.fromJson(Map<String, Object?> json) => QuoteLine(
    position: Json.integer(json, 'position'),
    label: Json.string(json, 'label'),
    quantityMilli: Json.integer(json, 'quantity_milli'),
    unit: Json.stringOrNull(json, 'unit'),
    unitPrice: Json.integer(json, 'unit_price'),
    netAmount: Json.integer(json, 'net_amount'),
    taxRatePcm: Json.integer(json, 'tax_rate_pcm'),
  );
}
