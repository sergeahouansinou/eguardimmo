import '../../../../core/utils/json_reader.dart';

class const UnitPhoto({
  required final String id,
  final String? caption,
  required final bool isCover,
  required final int position,
  required final String contentType,
  required final int sizeBytes,
}) {
  static const maxPerUnit = 12;
  static const maxBytes = 8 * 1024 * 1024;

  factory UnitPhoto.fromJson(Map<String, Object?> json) => UnitPhoto(
    id: Json.string(json, 'id'),
    caption: Json.stringOrNull(json, 'caption'),
    isCover: Json.boolean(json, 'is_cover'),
    position: Json.integer(json, 'position'),
    contentType: Json.string(json, 'content_type'),
    sizeBytes: Json.integer(json, 'size_bytes'),
  );
}
