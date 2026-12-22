import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/json_reader.dart';
import 'invoice_enums.dart';

/// Valeur d'un référentiel de l'organisation (`/catalog/vocabularies/{v}/terms`).
class const CatalogTerm({
  required final String id,
  required final String key,
  required final String label,
  required final Map<String, Object?> metadata,
  required final bool archived,
  required final bool hidden,
  final String? semanticKey,
}) {
  factory CatalogTerm.fromJson(Map<String, Object?> json) {
    final labels = Json.child(json, 'labels');
    final label = labels['fr'] ?? labels.values.firstOrNull;
    return CatalogTerm(
      id: Json.string(json, 'id'),
      key: Json.string(json, 'key'),
      label: label is String
          ? label
          : throw const FormatException('Libellé du référentiel absent'),
      semanticKey: Json.stringOrNull(json, 'semantic_key'),
      metadata: Json.child(json, 'metadata'),
      archived: Json.boolean(json, 'archived'),
      hidden: Json.boolean(json, 'hidden'),
    );
  }

  bool get isUsable => !archived && !hidden;
}

/// Taux de TVA proposé par le serveur ; l'application n'en invente aucun.
class const TaxRateOption({
  required final String key,
  required final String label,
  required final TaxCategory category,
  required final int ratePcm,
}) {
  /// Les taux de TVA en vigueur à [today] ; le serveur reste juge de ceux
  /// qu'il autorise pour la nature de ligne et le destinataire.
  static List<TaxRateOption> from(List<CatalogTerm> terms, DateTime today) {
    final day = Formatters.isoDate(today);
    return [
      for (final term in terms)
        if (term.isUsable &&
            term.metadata['tax_code'] == 'vat' &&
            term.metadata['category'] is String &&
            term.metadata['rate_pcm'] is int &&
            _started(term.metadata['effective_from'], day) &&
            _notEnded(term.metadata['effective_to'], day))
          TaxRateOption(
            key: term.key,
            label: term.label,
            category: TaxCategory.parse(term.metadata['category']! as String),
            ratePcm: term.metadata['rate_pcm']! as int,
          ),
    ];
  }

  static bool _started(Object? from, String day) =>
      from is! String || from.compareTo(day) <= 0;

  static bool _notEnded(Object? to, String day) =>
      to is! String || to.compareTo(day) >= 0;
}

/// Destinataire proposé dans la recherche (`GET /parties`).
class const PartySummary({
  required final String id,
  required final String name,
  required final bool isCompany,
  final String? email,
}) {
  factory PartySummary.fromJson(Map<String, Object?> json) => PartySummary(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'display_name'),
    isCompany: Json.string(json, 'kind') == 'company',
    email: Json.stringOrNull(json, 'primary_email'),
  );

  String get kindLabel => isCompany ? 'Société' : 'Particulier';
}

/// Fiche minimale du destinataire d'une pièce (`GET /parties/{id}`) : nom et
/// adresse e-mail principale, seuls éléments utiles à l'envoi.
class const PartyContact({
  required final String id,
  required final String name,
  required final bool isCompany,
  final String? email,
}) {
  factory PartyContact.fromJson(Map<String, Object?> json) {
    String? email;
    for (final entry in Json.list(json['contact_points'], 'coordonnées')) {
      final point = Json.object(entry, 'coordonnée');
      if (Json.string(point, 'type') == 'email' &&
          Json.boolean(point, 'is_primary')) {
        email = Json.string(point, 'value');
      }
    }
    return PartyContact(
      id: Json.string(json, 'id'),
      name: Json.string(json, 'display_name'),
      isCompany: Json.string(json, 'kind') == 'company',
      email: email,
    );
  }

  String get kindLabel => isCompany ? 'société' : 'particulier';
}
