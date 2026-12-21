import '../../../../../../core/services/api_client.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../../../../../core/utils/path_ids.dart';
import '../../common/models/charges_enums.dart';
import '../models/charge_key.dart';

class const KeyShareInput(final String unitId, final int weight) {
  Map<String, Object?> toJson() => {'unit_id': unitId, 'weight': weight};
}

class const KeysService(final ApiClient _api) {
  String _base(String organization, String propertyId) =>
      '/org/${PathIds.segment(organization)}/charges/properties/'
      '${PathIds.uuid(propertyId)}/charge-keys';

  Future<List<ChargeKey>> list(String organization, String propertyId) async =>
      [
        for (final entry in Json.dataList(
          await _api.get(_base(organization, propertyId)),
          'clés',
        ))
          ChargeKey.fromJson(Json.object(entry, 'clé')),
      ];

  Future<ChargeKey> create(
    String organization,
    String propertyId, {
    required String label,
    required KeyKind kind,
    required String validFrom,
    required List<KeyShareInput> shares,
    required String idempotencyKey,
  }) async => ChargeKey.fromJson(
    Json.data(
      await _api.post(
        _base(organization, propertyId),
        body: {
          'label': label.trim(),
          'kind': kind.key,
          'valid_from': validFrom,
          'shares': [for (final share in shares) share.toJson()],
        },
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'clé',
    ),
  );

  Future<ChargeKey> addVersion(
    String organization,
    String propertyId,
    String keyId, {
    required String validFrom,
    required List<KeyShareInput> shares,
    required String idempotencyKey,
  }) async => ChargeKey.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization, propertyId)}/${PathIds.uuid(keyId)}/versions',
        body: {
          'valid_from': validFrom,
          'shares': [for (final share in shares) share.toJson()],
        },
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'clé',
    ),
  );

  Future<ChargeKey> archive(
    String organization,
    String propertyId,
    String keyId, {
    required String idempotencyKey,
  }) async => ChargeKey.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization, propertyId)}/${PathIds.uuid(keyId)}/archive',
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'clé',
    ),
  );
}
