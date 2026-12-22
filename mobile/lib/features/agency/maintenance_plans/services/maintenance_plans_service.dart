import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/maintenance_plan.dart';
import '../models/plan_draft.dart';

/// Plans de maintenance de l'agence. Le prochain passage, le retard et l'état
/// actif sont ceux du serveur ; rien n'est recalculé ici.
class const MaintenancePlansService(final ApiClient _api) {
  Future<List<MaintenancePlan>> list(String organization) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            _base(organization),
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'plans',
          MaintenancePlan.fromJson,
        ),
      );

  Future<MaintenancePlan> detail(String organization, String id) async =>
      MaintenancePlan.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/${PathIds.uuid(id)}'),
          'plan',
        ),
      );

  Future<MaintenancePlan> create(
    String organization,
    PlanDraft draft, {
    required String idempotencyKey,
  }) async => MaintenancePlan.fromJson(
    Json.data(
      await _api.post(
        _base(organization),
        body: draft.toJson(),
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'plan',
    ),
  );

  Future<MaintenancePlan> activate(String organization, String id) =>
      _toggle(organization, id, 'activate');

  Future<MaintenancePlan> deactivate(String organization, String id) =>
      _toggle(organization, id, 'deactivate');

  Future<void> delete(String organization, String id) async {
    await _api.delete('${_base(organization)}/${PathIds.uuid(id)}');
  }

  /// Nombre d'interventions que le serveur vient de générer.
  Future<int> generate(String organization) async => Json.integer(
    Json.data(await _api.post('${_base(organization)}/generate'), 'génération'),
    'generated',
  );

  Future<MaintenancePlan> _toggle(
    String organization,
    String id,
    String action,
  ) async => MaintenancePlan.fromJson(
    Json.data(
      await _api.post('${_base(organization)}/${PathIds.uuid(id)}/$action'),
      'plan',
    ),
  );

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/maintenance-plans';
}
