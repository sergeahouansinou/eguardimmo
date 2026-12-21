import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';
import '../models/messaging_scope.dart';
import '../models/recipient_choice.dart';

/// Annuaire des destinataires d'un nouveau fil de l'équipe : le serveur n'a
/// pas de route dédiée, les fiches viennent des listes du reporting
/// (pagination par page, `meta.page` et `meta.last_page`).
class const ComposeDirectoryService(final ApiClient _api) {
  static const pageSize = 20;

  Future<RecipientPage> tenants(
    ThreadsEndpoint endpoint, {
    String query = '',
    int page = 1,
  }) => _page(
    endpoint.reporting('tenants'),
    query,
    page,
    RecipientChoice.fromTenant,
  );

  Future<RecipientPage> mandants(
    ThreadsEndpoint endpoint, {
    String query = '',
    int page = 1,
  }) => _page(
    endpoint.reporting('mandants'),
    query,
    page,
    RecipientChoice.fromMandant,
  );

  Future<List<LeaseChoice>> leases(
    ThreadsEndpoint endpoint,
    String partyId,
  ) async {
    final path = endpoint.reporting('leases');
    final body = await _api.get(
      path,
      query: {'tenant': partyId, 'per_page': 50},
    );
    return [
      for (final entry in Json.dataList(body, path))
        LeaseChoice.fromJson(Json.object(entry, 'bail')),
    ];
  }

  Future<RecipientPage> _page(
    String path,
    String query,
    int page,
    RecipientChoice Function(Map<String, Object?> json) parse,
  ) async {
    final body = await _api.get(
      path,
      query: {
        'page': page,
        'per_page': pageSize,
        if (query.isNotEmpty) 'q': query,
      },
    );
    final root = Json.object(body, path);
    final meta = Json.child(root, 'meta');
    return RecipientPage(
      items: [
        for (final entry in Json.dataList(root, path))
          parse(Json.object(entry, 'fiche')),
      ],
      hasMore: Json.integer(meta, 'page') < Json.integer(meta, 'last_page'),
    );
  }
}
