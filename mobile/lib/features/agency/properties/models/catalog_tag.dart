import '../../../../core/utils/json_reader.dart';

class const CatalogTag({
  required final String id,
  required final String name,
  required final String slug,
  final String? color,
}) {
  factory CatalogTag.fromJson(Map<String, Object?> json) => CatalogTag(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
    slug: Json.string(json, 'slug'),
    color: Json.stringOrNull(json, 'color'),
  );

  static List<CatalogTag> list(Object? value) => [
    for (final entry in Json.list(value, 'tags'))
      CatalogTag.fromJson(Json.object(entry, 'étiquette')),
  ];
}
