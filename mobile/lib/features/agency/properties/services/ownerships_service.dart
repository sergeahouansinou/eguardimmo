import '../../../../core/services/api_client.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/ownership.dart';

class const OwnershipsService(final ApiClient _api) {
  Future<List<Ownership>> ownerships(
    String organization,
    String unitId,
  ) async => [
    for (final entry in Json.dataList(
      await _api.get(_base(organization, unitId)),
      'propriétaires',
    ))
      Ownership.fromJson(Json.object(entry, 'propriétaire')),
  ];

  Future<Ownership> add(
    String organization,
    String unitId, {
    required String partyId,
    required int shareBp,
    required OwnershipNature nature,
    required DateTime validFrom,
    DateTime? validTo,
  }) async => Ownership.fromJson(
    Json.data(
      await _api.post(
        _base(organization, unitId),
        body: {
          'party_id': PathIds.uuid(partyId),
          'share_bp': shareBp,
          'nature': nature.key,
          'valid_from': Formatters.isoDate(validFrom),
          'valid_to': validTo == null ? null : Formatters.isoDate(validTo),
        },
      ),
      'propriétaire',
    ),
  );

  Future<Ownership> end(
    String organization,
    String unitId,
    String ownershipId, {
    required DateTime validTo,
  }) async => Ownership.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization, unitId)}/${PathIds.uuid(ownershipId)}/end',
        body: {'valid_to': Formatters.isoDate(validTo)},
      ),
      'propriétaire',
    ),
  );

  Future<String> partyName(
    String organization,
    String partyId,
  ) async => Json.string(
    Json.data(
      await _api.get(
        '/org/${PathIds.segment(organization)}/parties/${PathIds.uuid(partyId)}',
      ),
      'contact',
    ),
    'display_name',
  );

  String _base(String organization, String unitId) =>
      '/org/${PathIds.segment(organization)}/units/${PathIds.uuid(unitId)}/ownerships';
}
