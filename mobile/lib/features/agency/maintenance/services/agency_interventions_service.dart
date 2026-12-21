import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../models/agency_intervention.dart';
import '../models/intervention_list.dart';
import '../models/quote_listing.dart';

/// Lectures de l'espace maintenance : listes d'interventions (avec onglets et
/// indicateurs serveur), devis de l'agence et prévisualisation de soumission.
class const AgencyInterventionsService(final ApiClient _api) {
  Future<InterventionsPage> list(
    String organization, {
    InterventionTab tab = InterventionTab.open,
    String? origin,
    String? status,
  }) async {
    final items = <AgencyIntervention>[];
    InterventionsPage? first;
    String? cursor;
    for (var page = 0; page < CursorPages.maxPages; page++) {
      final body = Json.object(
        await _api.get(
          '${_org(organization)}/interventions',
          query: {
            'tab': tab.key,
            'origin': ?origin,
            'status': ?status,
            'per_page': CursorPages.pageSize,
            'cursor': ?cursor,
          },
        ),
        'interventions',
      );
      items.addAll([
        for (final entry in Json.dataList(body, 'interventions'))
          AgencyIntervention.fromJson(Json.object(entry, 'intervention')),
      ]);
      final meta = Json.child(body, 'meta');
      first ??= InterventionsPage(
        items: items,
        tabs: InterventionTabCounts.fromJson(Json.child(meta, 'tabs')),
        kpis: InterventionKpis.fromJson(Json.child(meta, 'kpis')),
      );
      cursor = Json.stringOrNull(meta, 'next_cursor');
      if (cursor == null) return first;
    }
    throw const ListTruncatedException();
  }

  Future<List<QuoteListing>> quotes(
    String organization, {
    List<String> statuses = const [],
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}/quotes',
        query: {
          if (statuses.isNotEmpty) 'status[]': statuses,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'devis',
      QuoteListing.fromJson,
    ),
  );

  Future<QuoteSubmission> submission(
    String organization,
    String quoteId,
  ) async => QuoteSubmission.fromJson(
    Json.data(
      await _api.get(
        '${_org(organization)}/quotes/${PathIds.uuid(quoteId)}/submission',
      ),
      'soumission',
    ),
  );

  Future<void> submitQuote(
    String organization,
    String interventionId,
    String quoteId, {
    required String idempotencyKey,
  }) async {
    await _api.post(
      '${_org(organization)}/interventions/${PathIds.uuid(interventionId)}/quotes/${PathIds.uuid(quoteId)}/submit',
      headers: {'Idempotency-Key': idempotencyKey},
    );
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}
