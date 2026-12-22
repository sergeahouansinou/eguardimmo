import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/path_ids.dart';
import '../../maintenance/services/maintenance_catalog_service.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../models/service_request.dart';

/// Toutes les interventions de l'agence : la liste des demandes est filtrée,
/// recherchée et résumée côté application (ADR 0062), sans onglet serveur.
class const ServiceRequestsService(
  final ApiClient _api,
  final MaintenanceCatalogService _catalog,
) {
  Future<ServiceRequestsData> load(String organization) async {
    final (items, natures) = await (
      _list(organization),
      _catalog.natures(organization),
    ).read;
    return ServiceRequestsData(
      items: items,
      natureLabels: {for (final nature in natures) nature.id: nature.label},
    );
  }

  Future<ServiceRequest?> latest(String organization) async {
    final page = CursorPages.parse(
      await _api.get(
        '/org/${PathIds.segment(organization)}/interventions',
        query: {'per_page': 1},
      ),
      'demandes',
      ServiceRequest.fromJson,
    );
    return page.items.firstOrNull;
  }

  Future<List<ServiceRequest>> _list(String organization) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '/org/${PathIds.segment(organization)}/interventions',
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'demandes',
          ServiceRequest.fromJson,
        ),
      );
}
