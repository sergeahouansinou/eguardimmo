import '../../../../core/utils/json_reader.dart';
import 'document_kinds.dart';

/// Rattachement d'un fichier. Le type reste le texte du serveur : un
/// rattachement que l'application ne connaît pas (import ancien) s'affiche
/// sans faire échouer la liste.
class const DocumentSubject({
  required final String typeKey,
  required final String id,
}) {
  factory DocumentSubject.fromJson(Map<String, Object?> json) =>
      DocumentSubject(
        typeKey: Json.string(json, 'type'),
        id: Json.string(json, 'id'),
      );

  SubjectType? get type => SubjectType.named(typeKey);

  String get typeLabel => type?.label ?? 'Autre rattachement';

  String get key => '$typeKey:$id';

  @override
  bool operator ==(Object other) =>
      other is DocumentSubject && other.typeKey == typeKey && other.id == id;

  @override
  int get hashCode => Object.hash(typeKey, id);
}

class const DocumentFile({
  required final String id,
  required final String name,
  required final String mimeType,
  required final int sizeBytes,
  required final ScanStatus scanStatus,
  final DocumentSubject? subject,
  final DateTime? retentionUntil,
}) {
  factory DocumentFile.fromJson(Map<String, Object?> json) {
    final subject = Json.childOrNull(json, 'subject');
    return DocumentFile(
      id: Json.string(json, 'id'),
      name: Json.string(json, 'name'),
      mimeType: Json.string(json, 'mime_type'),
      sizeBytes: Json.integer(json, 'size_bytes'),
      scanStatus: ScanStatus.parse(Json.string(json, 'scan_status')),
      subject: subject == null ? null : DocumentSubject.fromJson(subject),
      retentionUntil: Json.dateOrNull(json, 'retention_until'),
    );
  }

  bool get isPdf => mimeType == 'application/pdf';

  bool get isImage => mimeType.startsWith('image/');

  String get typeLabel => switch (mimeType) {
    'application/pdf' => 'PDF',
    'image/jpeg' => 'Image JPEG',
    'image/png' => 'Image PNG',
    'image/webp' => 'Image WebP',
    _ => mimeType,
  };
}

class const LibraryDocument({
  required final String id,
  required final LibraryKind kind,
  required final DateTime createdAt,
  required final int lockVersion,
  required final DocumentFile file,
  final DateTime? archivedAt,
  final String? description,
}) {
  factory LibraryDocument.fromJson(Map<String, Object?> json) =>
      LibraryDocument(
        id: Json.string(json, 'id'),
        kind: LibraryKind.parse(Json.string(json, 'kind')),
        createdAt: Json.date(json, 'created_at'),
        lockVersion: Json.integer(json, 'lock_version'),
        file: DocumentFile.fromJson(Json.child(json, 'file')),
        archivedAt: Json.dateOrNull(json, 'archived_at'),
        description: Json.stringOrNull(json, 'description'),
      );

  bool get archived => archivedAt != null;

  DocumentSubject? get subject => file.subject;

  @override
  bool operator ==(Object other) =>
      other is LibraryDocument &&
      other.id == id &&
      other.lockVersion == lockVersion;

  @override
  int get hashCode => Object.hash(id, lockVersion);
}
