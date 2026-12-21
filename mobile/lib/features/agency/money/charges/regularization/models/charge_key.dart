import '../../../../../../core/utils/json_reader.dart';
import '../../common/models/charges_enums.dart';

class const KeyShare(final String unitId, final int weight) {
  factory KeyShare.fromJson(Map<String, Object?> json) =>
      KeyShare(Json.string(json, 'unit_id'), Json.integer(json, 'weight'));
}

class const KeyVersion({
  required final String id,
  required final DateTime validFrom,
  required final DateTime? validTo,
  required final List<KeyShare> shares,
}) {
  factory KeyVersion.fromJson(Map<String, Object?> json) => KeyVersion(
    id: Json.string(json, 'id'),
    validFrom: Json.day(json, 'valid_from'),
    validTo: Json.dateOrNull(json, 'valid_to'),
    shares: [
      for (final entry in Json.list(json['shares'], 'parts'))
        KeyShare.fromJson(Json.object(entry, 'part')),
    ],
  );
}

class const ChargeKey({
  required final String id,
  required final String propertyId,
  required final String label,
  required final KeyKind kind,
  required final bool archived,
  required final int lockVersion,
  required final List<KeyVersion> versions,
}) {
  factory ChargeKey.fromJson(Map<String, Object?> json) => ChargeKey(
    id: Json.string(json, 'id'),
    propertyId: Json.string(json, 'property_id'),
    label: Json.string(json, 'label'),
    kind: KeyKind.parse(Json.string(json, 'kind')),
    archived: Json.boolean(json, 'archived'),
    lockVersion: Json.integer(json, 'lock_version'),
    versions: [
      for (final entry in Json.list(json['versions'], 'versions'))
        KeyVersion.fromJson(Json.object(entry, 'version')),
    ],
  );

  KeyVersion? get current =>
      versions.where((v) => v.validTo == null).lastOrNull ??
      versions.lastOrNull;
}
