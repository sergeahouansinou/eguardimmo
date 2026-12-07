import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';

class const LeaseDocument({
  required final String id,
  required final String kind,
  final DateTime? sharedAt,
  final String? fileName,
  final String? mimeType,
  final int? sizeBytes,
}) {
  static const _kinds = {
    'signed_lease': 'Bail signé',
    'amendment': 'Avenant',
    'diagnostic': 'Diagnostic',
    'letter': 'Courrier',
    'attestation': 'Attestation',
    'other': 'Autre document',
  };

  static const _extensions = {
    'application/pdf': 'pdf',
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };

  static const openableTypes = {
    ...ApiClient.pdfContentTypes,
    ...ApiClient.imageContentTypes,
  };

  factory LeaseDocument.fromJson(Map<String, Object?> json) {
    final file = Json.childOrNull(json, 'file');
    return LeaseDocument(
      id: Json.string(json, 'id'),
      kind: Json.string(json, 'kind'),
      sharedAt: Json.dateOrNull(json, 'shared_at'),
      fileName: file == null ? null : Json.string(file, 'name'),
      mimeType: file == null ? null : Json.string(file, 'mime_type'),
      sizeBytes: file == null ? null : Json.integer(file, 'size_bytes'),
    );
  }

  String get kindLabel => _kinds[kind] ?? 'Document';

  bool get openable => openableTypes.contains(mimeType);

  bool get isPdf => ApiClient.pdfContentTypes.contains(mimeType);

  String? get shareName {
    final extension = _extensions[mimeType];
    if (extension == null) return null;
    final name = fileName ?? kindLabel;
    final dot = name.lastIndexOf('.');
    final base = dot > 0 ? name.substring(0, dot) : name;
    return '$base.$extension';
  }
}

class const LeaseDocuments({
  required final String leaseId,
  required final String leaseReference,
  required final List<LeaseDocument> documents,
}) {}
