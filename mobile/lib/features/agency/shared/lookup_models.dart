import '../../../core/utils/json_reader.dart';

class const PartyOption({
  required final String id,
  required final String name,
  required final String kind,
  final String? email,
  final String? phone,
}) {
  factory PartyOption.fromJson(Map<String, Object?> json) => PartyOption(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'display_name'),
    kind: Json.string(json, 'kind'),
    email: Json.stringOrNull(json, 'primary_email'),
    phone: Json.stringOrNull(json, 'primary_phone'),
  );

  String? get contact =>
      [?phone, ?email].isEmpty ? null : [?phone, ?email].join(' · ');
}

class const UnitOption({
  required final String id,
  required final String reference,
  required final String propertyId,
  required final String propertyName,
  final String? typeLabel,
}) {
  factory UnitOption.fromJson(Map<String, Object?> json) {
    final property = Json.child(json, 'property');
    final type = Json.childOrNull(json, 'unit_type');
    return UnitOption(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      propertyId: Json.string(property, 'id'),
      propertyName: Json.string(property, 'name'),
      typeLabel: type == null ? null : Json.string(type, 'label'),
    );
  }

  String get title => '$propertyName · $reference';
}

class const PropertyOption({
  required final String id,
  required final String name,
  required final String city,
}) {
  factory PropertyOption.fromJson(Map<String, Object?> json) => PropertyOption(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
    city: Json.string(Json.child(json, 'address'), 'city'),
  );
}
