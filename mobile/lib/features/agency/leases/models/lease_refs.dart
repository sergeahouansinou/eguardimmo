import '../../../../core/utils/json_reader.dart';

class const UnitRef({
  required final String id,
  final String? reference,
  final String? propertyId,
  final String? propertyName,
}) {
  factory UnitRef.fromJson(Map<String, Object?> json) {
    final property = Json.childOrNull(json, 'property');
    return UnitRef(
      id: Json.string(json, 'id'),
      reference: Json.stringOrNull(json, 'reference'),
      propertyId: property == null ? null : Json.string(property, 'id'),
      propertyName: property == null ? null : Json.string(property, 'name'),
    );
  }

  String get label => switch ((propertyName, reference)) {
    (final name?, final reference?) => '$name · $reference',
    (null, final reference?) => reference,
    _ => 'Lot',
  };
}

class const PartyRef({
  required final String id,
  required final String name,
  required final String kind,
  required final bool anonymized,
}) {
  factory PartyRef.fromJson(Map<String, Object?> json) => PartyRef(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'display_name'),
    kind: Json.string(json, 'kind'),
    anonymized: Json.boolean(json, 'is_anonymized'),
  );

  String get label => anonymized ? 'Contact anonymisé' : name;
}

class const ComponentRef({
  required final String id,
  final String? key,
  final String? label,
  final String? semanticKey,
}) {
  factory ComponentRef.fromJson(Map<String, Object?> json) => ComponentRef(
    id: Json.string(json, 'id'),
    key: Json.stringOrNull(json, 'key'),
    label: Json.stringOrNull(json, 'label'),
    semanticKey: Json.stringOrNull(json, 'semantic_key'),
  );

  String get name => label ?? 'Composante';

  bool get isDeposit => semanticKey == 'deposit';

  bool get isRent => semanticKey == 'rent';

  bool get isCharges => semanticKey == 'charges';
}
