import '../../../../core/utils/json_reader.dart';

enum RegisterDocumentKind(final String key, final String label) {
  mandate('mandate', 'Mandat'),
  lease('lease', 'Bail'),
  diagnostic('diagnostic', 'Diagnostic'),
  photo('photo', 'Photo'),
  quote('quote', 'Devis'),
  compliance('compliance', 'Conformité'),
  report('report', 'Compte rendu'),
  other('other', 'Autre');

  static RegisterDocumentKind parse(String value) {
    for (final kind in values) {
      if (kind.key == value) return kind;
    }
    throw FormatException('Type de document inconnu : $value');
  }
}

enum RegisterScanStatus(final String label) {
  pending('Analyse en cours'),
  clean('Analysé, sans risque'),
  infected('Fichier infecté'),
  unverifiable('Analyse impossible');

  static RegisterScanStatus parse(String value) => switch (value) {
    'pending' => pending,
    'clean' => clean,
    'infected' => infected,
    'unverifiable' => unverifiable,
    _ => throw FormatException('Statut d’analyse inconnu : $value'),
  };
}

class const RegisterDocumentSharing({
  required final bool mandant,
  required final bool tenant,
}) {
  String get text => switch ((mandant, tenant)) {
    (true, true) => 'Mandant et locataire',
    (true, false) => 'Mandant',
    (false, true) => 'Locataire',
    _ => 'Interne',
  };
}

class const RegisterDocument({
  required final String id,
  required final RegisterDocumentKind kind,
  required final String? description,
  required final DateTime createdAt,
  required final bool archived,
  required final String fileId,
  required final String fileName,
  required final String mimeType,
  required final int sizeBytes,
  required final RegisterScanStatus scanStatus,
  required final String? subjectType,
  required final String? subjectLabel,
  required final RegisterDocumentSharing? sharing,
}) {
  factory RegisterDocument.fromJson(Map<String, Object?> json) {
    final file = Json.child(json, 'file');
    final subject = Json.childOrNull(json, 'subject');
    final sharing = Json.childOrNull(json, 'sharing');
    return RegisterDocument(
      id: Json.string(json, 'id'),
      kind: RegisterDocumentKind.parse(Json.string(json, 'kind')),
      description: Json.stringOrNull(json, 'description'),
      createdAt: Json.date(json, 'created_at'),
      archived: json['archived_at'] != null,
      fileId: Json.string(file, 'id'),
      fileName: Json.string(file, 'name'),
      mimeType: Json.string(file, 'mime_type'),
      sizeBytes: Json.integer(file, 'size_bytes'),
      scanStatus: RegisterScanStatus.parse(Json.string(file, 'scan_status')),
      subjectType: subject == null ? null : Json.string(subject, 'type'),
      subjectLabel: subject == null
          ? null
          : Json.stringOrNull(subject, 'label'),
      sharing: sharing == null
          ? null
          : RegisterDocumentSharing(
              mandant: Json.boolean(sharing, 'mandant'),
              tenant: Json.boolean(sharing, 'tenant'),
            ),
    );
  }

  String get subjectText {
    final label = subjectLabel;
    final type = subjectTypeLabel;
    if (type == null) return 'Aucun rattachement';
    return label == null ? type : '$type · $label';
  }

  String? get subjectTypeLabel => switch (subjectType) {
    null => null,
    'organization' => 'Agence',
    'unit' => 'Lot',
    'party' => 'Contact',
    'equipment' => 'Équipement',
    'lease' => 'Bail',
    'mandate' => 'Mandat',
    final other => other,
  };
}
