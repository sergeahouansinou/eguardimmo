import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/equipment.dart';
import '../models/equipment_draft.dart';

/// Équipements de l'agence. Le statut et le numéro de version restent ceux du
/// serveur : une écriture renvoie la fiche telle qu'il l'a enregistrée.
class const EquipmentService(final ApiClient _api) {
  Future<List<Equipment>> list(String organization) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        _base(organization),
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      'équipements',
      Equipment.fromJson,
    ),
  );

  Future<EquipmentDetail> detail(String organization, String id) async =>
      EquipmentDetail.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/${PathIds.uuid(id)}'),
          'équipement',
        ),
      );

  Future<EquipmentDetail> changeStatus(
    String organization,
    String id,
    EquipmentStatus status, {
    required int lockVersion,
  }) async => EquipmentDetail.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/${PathIds.uuid(id)}/status',
        body: {'status': status.key, 'lock_version': lockVersion},
      ),
      'équipement',
    ),
  );

  Future<Equipment> create(
    String organization,
    EquipmentDraft draft, {
    required String idempotencyKey,
  }) async => Equipment.fromJson(
    Json.data(
      await _api.post(
        _base(organization),
        body: draft.toJson(),
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'équipement',
    ),
  );

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/equipment';
}
