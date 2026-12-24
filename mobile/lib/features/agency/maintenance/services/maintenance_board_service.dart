import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../models/agency_intervention.dart';
import '../models/maintenance_board.dart';

/// Lectures du tableau de maintenance : chiffres du serveur et journal complet
/// (tous les statuts, sans onglet).
class const MaintenanceBoardService(final ApiClient _api) {
  Future<MaintenanceOverview> overview(String organization) async =>
      MaintenanceOverview.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/maintenance/overview'),
          'aperçu de la maintenance',
        ),
      );

  Future<List<AgencyIntervention>> interventions(String organization) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_org(organization)}/interventions',
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'interventions',
          AgencyIntervention.fromJson,
        ),
      );

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}
