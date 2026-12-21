import '../../../../../core/utils/json_reader.dart';

/// Terme du vocabulaire `tax_rate` : la clé part dans les devis et factures,
/// le serveur vérifie qu'il est valide à la date du document pour le pays.
class const TaxRateOption({
  required final String key,
  required final String label,
  required final int ratePcm,
  required final String country,
  final DateTime? effectiveFrom,
  final DateTime? effectiveTo,
}) {
  factory TaxRateOption.fromJson(Map<String, Object?> json) {
    final labels = Json.child(json, 'labels');
    final metadata = Json.child(json, 'metadata');
    return TaxRateOption(
      key: Json.string(json, 'key'),
      label:
          Json.stringOrNull(labels, 'fr') ??
          Json.stringOrNull(labels, 'en') ??
          Json.string(json, 'key'),
      ratePcm: Json.integer(metadata, 'rate_pcm'),
      country: Json.string(metadata, 'country'),
      effectiveFrom: metadata['effective_from'] == null
          ? null
          : Json.day(metadata, 'effective_from'),
      effectiveTo: metadata['effective_to'] == null
          ? null
          : Json.day(metadata, 'effective_to'),
    );
  }

  bool validOn(DateTime day) =>
      (effectiveFrom == null || !day.isBefore(effectiveFrom!)) &&
      (effectiveTo == null || !day.isAfter(effectiveTo!));

  bool availableFor(String? country, DateTime day) =>
      (country == null || this.country == country) && validOn(day);
}
