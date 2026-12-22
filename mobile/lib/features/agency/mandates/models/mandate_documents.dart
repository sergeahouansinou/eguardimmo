import '../../../../core/utils/json_reader.dart';
import 'mandate_enums.dart';

class const MandateDocument({
  required final String id,
  required final String storedFileId,
  required final MandateDocumentKind kind,
  required final bool uploadedByOwner,
  required final DateTime? sharedAt,
  required final DateTime? revokedAt,
}) {
  factory MandateDocument.fromJson(Map<String, Object?> json) =>
      MandateDocument(
        id: Json.string(json, 'id'),
        storedFileId: Json.string(json, 'stored_file_id'),
        kind: MandateDocumentKind.parse(Json.string(json, 'kind')),
        uploadedByOwner: Json.string(json, 'uploaded_by_kind') == 'owner',
        sharedAt: Json.dateOrNull(json, 'shared_at'),
        revokedAt: Json.dateOrNull(json, 'revoked_at'),
      );

  bool get isShared => revokedAt == null;
}

/// Pièce de la bibliothèque déposée pour un mandat : seules celles-là se
/// partagent avec le mandant.
class const LibraryFile({
  required final String fileId,
  required final String name,
  required final String mimeType,
  required final int sizeBytes,
  required final bool readable,
  required final String kind,
  required final DateTime? filedAt,
}) {
  factory LibraryFile.fromJson(Map<String, Object?> json) {
    final file = Json.child(json, 'file');
    return LibraryFile(
      fileId: Json.string(file, 'id'),
      name: Json.string(file, 'name'),
      mimeType: Json.string(file, 'mime_type'),
      sizeBytes: Json.integer(file, 'size_bytes'),
      readable: Json.string(file, 'scan_status') == 'clean',
      kind: Json.string(json, 'kind'),
      filedAt: Json.dateOrNull(json, 'created_at'),
    );
  }
}

/// Pièce listée par la vue d'ensemble du mandat (Reporting) : pièces
/// partagées ou retirées du partage, et mandat signé.
class const OverviewDocument({
  required final String kind,
  required final String name,
  required final DateTime date,
  required final String fileId,
  required final bool isShared,
}) {
  static OverviewDocument? tryParse(Map<String, Object?> json) {
    final fileId = Json.stringOrNull(json, 'file_id');
    if (fileId == null) return null;
    return OverviewDocument(
      kind: Json.string(json, 'kind'),
      name: Json.string(json, 'name'),
      date: Json.day(json, 'date'),
      fileId: fileId,
      isShared: Json.boolean(json, 'is_shared'),
    );
  }
}

class const UploadedFile({
  required final String id,
  required final String name,
}) {
  factory UploadedFile.fromJson(Map<String, Object?> json) => UploadedFile(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
  );
}
