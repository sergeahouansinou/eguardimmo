import '../../../../core/utils/json_reader.dart';
import 'catalog_tag.dart';
import 'property_address.dart';

enum PropertyType(final String key, final String label) {
  building('building', 'Immeuble'),
  house('house', 'Maison'),
  complex('complex', 'Ensemble immobilier');

  static PropertyType parse(String key) {
    for (final type in values) {
      if (type.key == key) return type;
    }
    throw FormatException('Type de bien inconnu : $key');
  }
}

class const PropertySummary({
  required final String id,
  required final String name,
  required final PropertyType type,
  required final PropertyAddress address,
  required final int activeUnitsCount,
  final DateTime? archivedAt,
}) {
  factory PropertySummary.fromJson(Map<String, Object?> json) =>
      PropertySummary(
        id: Json.string(json, 'id'),
        name: Json.string(json, 'name'),
        type: PropertyType.parse(Json.string(json, 'type')),
        address: PropertyAddress.fromJson(Json.child(json, 'address')),
        activeUnitsCount: Json.integer(json, 'active_units_count'),
        archivedAt: Json.dateOrNull(json, 'archived_at'),
      );

  bool get isArchived => archivedAt != null;
}

class const PropertyDetail({
  required final PropertySummary summary,
  required final Map<String, Object?> customFields,
  required final int lockVersion,
  required final List<CatalogTag> tags,
}) {
  factory PropertyDetail.fromJson(Map<String, Object?> json) => PropertyDetail(
    summary: PropertySummary.fromJson(json),
    customFields: Json.child(json, 'custom_fields'),
    lockVersion: Json.integer(json, 'lock_version'),
    tags: CatalogTag.list(json['tags']),
  );

  String get id => summary.id;
  String get name => summary.name;
  PropertyType get type => summary.type;
  PropertyAddress get address => summary.address;
  bool get isArchived => summary.isArchived;
}
