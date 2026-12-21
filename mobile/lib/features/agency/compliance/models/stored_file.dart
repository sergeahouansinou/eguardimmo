import '../../../../core/utils/json_reader.dart';

/// Réponse de `POST /documents/files` (StoredFileResource).
class const StoredFile({required final String id, required final String name}) {
  factory StoredFile.fromJson(Map<String, Object?> json) =>
      StoredFile(id: Json.string(json, 'id'), name: Json.string(json, 'name'));
}
