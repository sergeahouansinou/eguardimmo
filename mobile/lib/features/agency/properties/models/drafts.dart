import 'property.dart';
import 'property_address.dart';

class const PropertyDraft({
  required final String name,
  required final PropertyType type,
  required final PropertyAddress address,
  required final Map<String, Object?> customFields,
  required final List<String> tagIds,
}) {
  Map<String, Object?> createBody() => {
    'name': name.trim(),
    'type': type.key,
    'address': address.toJson(),
    'custom_fields': customFields,
    'tag_ids': tagIds,
  };

  Map<String, Object?> updateBody(int lockVersion) => {
    ...createBody(),
    'lock_version': lockVersion,
  };
}

class const UnitDraft({
  required final String propertyId,
  final String? parentUnitId,
  required final String unitTypeTermId,
  required final String reference,
  final int? floor,
  final int? surfaceHundredths,
  required final Map<String, Object?> characteristics,
  required final Map<String, Object?> customFields,
  required final List<String> tagIds,
}) {
  Map<String, Object?> _shared() => {
    'reference': reference.trim(),
    'floor': floor,
    'surface_hundredths': surfaceHundredths,
    'characteristics': characteristics,
    'custom_fields': customFields,
    'tag_ids': tagIds,
  };

  Map<String, Object?> createBody() => {
    'property_id': propertyId,
    'parent_unit_id': parentUnitId,
    'unit_type_term_id': unitTypeTermId,
    ..._shared(),
  };

  Map<String, Object?> updateBody({
    required int lockVersion,
    required String? originalParentId,
    required String originalTypeId,
  }) => {
    'lock_version': lockVersion,
    if (parentUnitId != originalParentId) 'parent_unit_id': parentUnitId,
    if (unitTypeTermId != originalTypeId) 'unit_type_term_id': unitTypeTermId,
    ..._shared(),
  };
}

class const PropertyFormArgs({
  final String? propertyId,
  final String? defaultCountry,
}) {}

class const UnitFormArgs({
  final String? unitId,
  final String? propertyId,
  final String? propertyName,
  final String? parentUnitId,
  final String? parentLabel,
}) {}
