import '../../../core/utils/json_reader.dart';

const _documentKinds = {
  'mandate': 'Mandat signé',
  'amendment': 'Avenant',
  'diagnostic': 'Diagnostic',
  'insurance': 'Assurance',
  'other': 'Autre document',
};

const _fileTypes = {
  'application/pdf': 'PDF',
  'image/jpeg': 'JPEG',
  'image/png': 'PNG',
  'image/webp': 'WebP',
};

enum DocumentCategory(final String label) {
  mandate('Mandat'),
  statements('Relevés'),
  fiscal('Fiscal'),
  diagnostics('Diagnostics'),
  insurance('Assurance'),
  other('Autre'),
}

class const OwnerDocument({
  required final String id,
  required final String kind,
  required final bool byAgency,
  required final String agencyName,
  final String? name,
  final String? mimeType,
  final int? sizeBytes,
  final DateTime? sharedAt,
  final String? mandateReference,
}) {
  factory OwnerDocument.fromJson(Map<String, Object?> json) => OwnerDocument(
    id: Json.string(json, 'id'),
    kind: Json.string(json, 'kind'),
    byAgency: Json.string(json, 'uploaded_by') == 'agency',
    agencyName:
        Json.stringOrNull(Json.child(json, 'agency'), 'name') ?? 'Agence',
    name: Json.stringOrNull(json, 'name'),
    mimeType: Json.stringOrNull(json, 'mime_type'),
    sizeBytes: Json.integerOrNull(json, 'size_bytes'),
    sharedAt: Json.dateOrNull(json, 'shared_at'),
    mandateReference: _mandateReference(json),
  );

  static String? _mandateReference(Map<String, Object?> json) {
    final mandate = Json.childOrNull(json, 'mandate');
    return mandate == null ? null : Json.stringOrNull(mandate, 'reference');
  }

  String get kindLabel => _documentKinds[kind] ?? 'Document';

  String get title => name ?? kindLabel;

  String? get fileType => _fileTypes[mimeType];

  DocumentCategory get category => switch (kind) {
    'mandate' || 'amendment' => DocumentCategory.mandate,
    'diagnostic' => DocumentCategory.diagnostics,
    'insurance' => DocumentCategory.insurance,
    _ => DocumentCategory.other,
  };
}
