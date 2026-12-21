import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/drafts.dart';
import '../models/occupancy.dart';
import '../models/unit.dart';
import 'paged_reader.dart';

class const UnitsService(final ApiClient _api) {
  static const occupancyChunk = 100;

  Future<Listing<UnitSummary>> units(
    String organization, {
    String? propertyId,
    String status = 'all',
  }) => PagedReader.readAll(
    (cursor) => _api.get(
      '${_org(organization)}/units',
      query: {
        'status': status,
        'property': ?(propertyId == null ? null : PathIds.uuid(propertyId)),
        'per_page': PagedReader.pageSize,
        'cursor': ?cursor,
      },
    ),
    'lots',
    UnitSummary.fromJson,
  );

  Future<UnitDetail> unit(String organization, String id) async =>
      UnitDetail.fromJson(
        Json.data(await _api.get(_path(organization, id)), 'lot'),
      );

  Future<UnitNode> tree(String organization, String id) async =>
      UnitNode.fromJson(
        Json.data(await _api.get('${_path(organization, id)}/annexes'), 'lot'),
      );

  Future<UnitDetail> create(String organization, UnitDraft draft) async =>
      UnitDetail.fromJson(
        Json.data(
          await _api.post(
            '${_org(organization)}/units',
            body: draft.createBody(),
          ),
          'lot',
        ),
      );

  Future<UnitDetail> update(
    String organization,
    String id,
    UnitDraft draft, {
    required int lockVersion,
    required String? originalParentId,
    required String originalTypeId,
  }) async => UnitDetail.fromJson(
    Json.data(
      await _api.patch(
        _path(organization, id),
        body: draft.updateBody(
          lockVersion: lockVersion,
          originalParentId: originalParentId,
          originalTypeId: originalTypeId,
        ),
      ),
      'lot',
    ),
  );

  Future<UnitDetail> archive(String organization, String id) async =>
      UnitDetail.fromJson(
        Json.data(await _api.post('${_path(organization, id)}/archive'), 'lot'),
      );

  Future<UnitDetail> restore(String organization, String id) async =>
      UnitDetail.fromJson(
        Json.data(
          await _api.delete('${_path(organization, id)}/archive'),
          'lot',
        ),
      );

  Future<List<Occupancy>> occupancy(
    String organization,
    Iterable<String> unitIds,
  ) async {
    final ids = unitIds.toSet().toList();
    final found = <Occupancy>[];
    for (var start = 0; start < ids.length; start += occupancyChunk) {
      final chunk = ids.skip(start).take(occupancyChunk);
      final body = await _api.get(
        '${_org(organization)}/leases/occupancy',
        query: {
          'units[]': [for (final id in chunk) PathIds.uuid(id)],
        },
      );
      for (final entry in Json.dataList(body, 'occupation')) {
        found.add(Occupancy.fromJson(Json.object(entry, 'occupation')));
      }
    }
    return found;
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';

  String _path(String organization, String id) =>
      '${_org(organization)}/units/${PathIds.uuid(id)}';
}
