import '../../../core/utils/json_reader.dart';

enum PrivacyKind(final String wire, final String label, final String hint) {
  access(
    'access',
    'Accès à mes données',
    'Copie des données que nous détenons.',
  ),
  portability(
    'portability',
    'Portabilité',
    'Mes données dans un format réutilisable.',
  ),
  rectification(
    'rectification',
    'Rectification',
    'Corriger une information inexacte.',
  ),
  restriction(
    'restriction',
    'Limitation du traitement',
    'Geler l’usage de mes données.',
  ),
  objection('objection', 'Opposition', 'M’opposer à un traitement.'),
  erasure('erasure', 'Effacement', 'Demander la suppression de mes données.');

  static PrivacyKind? parse(String wire) {
    for (final kind in values) {
      if (kind.wire == wire) return kind;
    }
    return null;
  }

  bool get needsProof =>
      this == access || this == portability || this == erasure;
}

enum PrivacyStatus(final String wire, final String label) {
  received('received', 'Reçue'),
  inProgress('in_progress', 'En cours'),
  completed('completed', 'Terminée'),
  refused('refused', 'Refusée');

  static PrivacyStatus parse(String wire) => values.firstWhere(
    (status) => status.wire == wire,
    orElse: () => received,
  );
}

class const PrivacyExport({
  required final bool available,
  required final DateTime? expiresAt,
  required final DateTime? downloadedAt,
}) {
  factory PrivacyExport.fromJson(Map<String, Object?> json) => PrivacyExport(
    available: Json.boolean(json, 'available'),
    expiresAt: Json.dateOrNull(json, 'expires_at'),
    downloadedAt: Json.dateOrNull(json, 'downloaded_at'),
  );
}

class const PrivacyRequest({
  required final String id,
  required final PrivacyKind? kind,
  required final String rawKind,
  required final PrivacyStatus status,
  required final DateTime receivedAt,
  required final DateTime deadline,
  required final DateTime? completedAt,
  required final String? refusalReason,
  required final PrivacyExport? export,
}) {
  factory PrivacyRequest.fromJson(Map<String, Object?> json) {
    final raw = Json.string(json, 'kind');
    final export = Json.childOrNull(json, 'export');
    return PrivacyRequest(
      id: Json.string(json, 'id'),
      kind: PrivacyKind.parse(raw),
      rawKind: raw,
      status: PrivacyStatus.parse(Json.string(json, 'status')),
      receivedAt: Json.date(json, 'received_at'),
      deadline: Json.date(json, 'deadline'),
      completedAt: Json.dateOrNull(json, 'completed_at'),
      refusalReason: Json.stringOrNull(json, 'refusal_reason'),
      export: export == null ? null : PrivacyExport.fromJson(export),
    );
  }

  String get label => kind?.label ?? rawKind;

  bool get exportAvailable => export?.available ?? false;
}
