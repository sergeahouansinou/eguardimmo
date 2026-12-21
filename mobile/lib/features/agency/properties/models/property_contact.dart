import '../../../../core/utils/json_reader.dart';

class const ContactCategoryRef({
  required final String id,
  required final String key,
  required final String label,
  final String? semanticKey,
}) {
  factory ContactCategoryRef.fromJson(Map<String, Object?> json) =>
      ContactCategoryRef(
        id: Json.string(json, 'id'),
        key: Json.string(json, 'key'),
        label: Json.string(json, 'label'),
        semanticKey: Json.stringOrNull(json, 'semantic_key'),
      );
}

class const PropertyContact({
  required final String id,
  required final String propertyId,
  final String? unitId,
  final String? unitReference,
  required final String partyId,
  required final String partyName,
  required final String partyKind,
  required final bool partyAnonymized,
  final ContactCategoryRef? category,
  required final DateTime createdAt,
}) {
  factory PropertyContact.fromJson(Map<String, Object?> json) {
    final party = Json.child(json, 'party');
    final category = Json.childOrNull(json, 'category');
    return PropertyContact(
      id: Json.string(json, 'id'),
      propertyId: Json.string(json, 'property_id'),
      unitId: Json.stringOrNull(json, 'unit_id'),
      unitReference: Json.stringOrNull(json, 'unit_reference'),
      partyId: Json.string(party, 'id'),
      partyName: Json.string(party, 'display_name'),
      partyKind: Json.string(party, 'kind'),
      partyAnonymized: Json.boolean(party, 'is_anonymized'),
      category: category == null ? null : ContactCategoryRef.fromJson(category),
      createdAt: Json.date(json, 'created_at'),
    );
  }

  String get scope =>
      unitReference == null ? 'Tout le bien' : 'Lot $unitReference';
}
