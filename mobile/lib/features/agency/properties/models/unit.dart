import '../../../../core/utils/json_reader.dart';
import 'catalog_tag.dart';
import 'unit_characteristics.dart';

class const UnitTypeRef({
  required final String id,
  required final String key,
  required final String label,
  final String? semanticKey,
}) {
  factory UnitTypeRef.fromJson(Map<String, Object?> json) => UnitTypeRef(
    id: Json.string(json, 'id'),
    key: Json.string(json, 'key'),
    label: Json.string(json, 'label'),
    semanticKey: Json.stringOrNull(json, 'semantic_key'),
  );

  UnitSense? get sense => UnitSense.of(semanticKey);
}

class const UnitSummary({
  required final String id,
  required final String propertyId,
  required final String propertyName,
  final String? parentUnitId,
  required final UnitTypeRef type,
  required final String reference,
  final int? floor,
  final int? surfaceHundredths,
  required final Map<String, Object?> characteristics,
  required final Map<String, Object?> customFields,
  required final int photoCount,
  final String? coverPhotoId,
  required final int lockVersion,
  final DateTime? archivedAt,
}) {
  factory UnitSummary.fromJson(Map<String, Object?> json) {
    final property = Json.child(json, 'property');
    return UnitSummary(
      id: Json.string(json, 'id'),
      propertyId: Json.string(property, 'id'),
      propertyName: Json.string(property, 'name'),
      parentUnitId: Json.stringOrNull(json, 'parent_unit_id'),
      type: UnitTypeRef.fromJson(Json.child(json, 'unit_type')),
      reference: Json.string(json, 'reference'),
      floor: Json.integerOrNull(json, 'floor'),
      surfaceHundredths: Json.integerOrNull(json, 'surface_hundredths'),
      characteristics: Json.child(json, 'characteristics'),
      customFields: Json.child(json, 'custom_fields'),
      photoCount: Json.integer(json, 'photo_count'),
      coverPhotoId: Json.stringOrNull(json, 'cover_photo_id'),
      lockVersion: Json.integer(json, 'lock_version'),
      archivedAt: Json.dateOrNull(json, 'archived_at'),
    );
  }

  bool get isArchived => archivedAt != null;
  bool get isAnnex => parentUnitId != null;
  String get title => '$propertyName · $reference';
}

class const UnitDetail({
  required final UnitSummary summary,
  required final List<CatalogTag> tags,
}) {
  factory UnitDetail.fromJson(Map<String, Object?> json) => UnitDetail(
    summary: UnitSummary.fromJson(json),
    tags: CatalogTag.list(json['tags']),
  );

  String get id => summary.id;
}

class const UnitNode({
  required final UnitSummary summary,
  required final List<UnitNode> annexes,
}) {
  factory UnitNode.fromJson(Map<String, Object?> json) => UnitNode(
    summary: UnitSummary.fromJson(json),
    annexes: [
      for (final entry in Json.list(json['annexes'], 'annexes'))
        UnitNode.fromJson(Json.object(entry, 'annexe')),
    ],
  );

  List<(UnitSummary unit, int depth)> flattenedAnnexes([int depth = 1]) => [
    for (final annex in annexes) ...[
      (annex.summary, depth),
      ...annex.flattenedAnnexes(depth + 1),
    ],
  ];
}
