import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/catalog_models.dart';

/// Lectures annexes d'une pièce : référentiels de l'organisation et
/// destinataires (parties).
class const InvoicingLookupService(final ApiClient _api) {
  static const partyPageSize = 20;

  Future<List<CatalogTerm>> itemTerms(String organization) =>
      _terms(organization, 'invoice_item');

  Future<List<CatalogTerm>> taxRates(String organization) =>
      _terms(organization, 'tax_rate');

  Future<List<CatalogTerm>> _terms(
    String organization,
    String vocabulary,
  ) async {
    final body = await _api.get(
      '${_base(organization)}/catalog/vocabularies/$vocabulary/terms',
    );
    return [
      for (final entry in Json.dataList(body, 'référentiel'))
        CatalogTerm.fromJson(Json.object(entry, 'valeur')),
    ];
  }

  Future<List<PartySummary>> searchParties(
    String organization,
    String query,
  ) async {
    final body = await _api.get(
      '${_base(organization)}/parties',
      query: {
        'per_page': partyPageSize,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return CursorPages.parse(
      body,
      'destinataires',
      PartySummary.fromJson,
    ).items;
  }

  Future<PartyContact> party(String organization, String id) async =>
      PartyContact.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/parties/${PathIds.uuid(id)}'),
          'destinataire',
        ),
      );

  String _base(String organization) => '/org/${PathIds.segment(organization)}';
}
