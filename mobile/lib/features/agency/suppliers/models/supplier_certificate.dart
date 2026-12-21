import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';

enum CertificateState(final String key, final String label) {
  valid('valid', 'Valide'),
  toRenew('to_renew', 'À renouveler'),
  expired('expired', 'Expirée');

  static CertificateState parse(String value) => values.firstWhere(
    (state) => state.key == value,
    orElse: () => throw FormatException('État de pièce inconnu : $value'),
  );
}

/// Pièce à échéance (assurance, attestation…) rattachée à un prestataire.
class const SupplierCertificate({
  required final String id,
  required final String typeId,
  required final String typeLabel,
  required final DateTime issuedOn,
  required final CertificateState state,
  final String? reference,
  final DateTime? expiresOn,
  final String? storedFileId,
}) {
  factory SupplierCertificate.fromJson(Map<String, Object?> json) {
    final type = Json.child(json, 'type');
    return SupplierCertificate(
      id: Json.string(json, 'id'),
      typeId: Json.string(type, 'id'),
      typeLabel: Json.string(type, 'label'),
      reference: Json.stringOrNull(json, 'reference'),
      issuedOn: Json.day(json, 'issued_on'),
      expiresOn: json['expires_on'] == null
          ? null
          : Json.day(json, 'expires_on'),
      state: CertificateState.parse(Json.string(json, 'state')),
      storedFileId: Json.stringOrNull(json, 'stored_file_id'),
    );
  }

  String get validity => switch (expiresOn) {
    null => 'Sans échéance',
    final date => 'Échéance le ${Formatters.dateLong(date)}',
  };
}

/// Type de pièce proposé à l'ajout : seuls les types sans champs
/// spécifiques à saisir, que l'application sait remplir.
class const CertificateType({
  required final String id,
  required final String key,
  required final String label,
}) {
  static const liabilityKey = 'professional_liability';

  static CertificateType? fromJson(Map<String, Object?> json) {
    if (Json.boolean(json, 'archived') || Json.boolean(json, 'hidden')) {
      return null;
    }
    final schema = Json.child(json, 'metadata')['data_schema'];
    if (schema is Map<String, Object?> && schema.isNotEmpty) return null;
    return CertificateType(
      id: Json.string(json, 'id'),
      key: Json.string(json, 'key'),
      label: Json.string(Json.child(json, 'labels'), 'fr'),
    );
  }
}

class const StoredFileRef({required final String id}) {
  factory StoredFileRef.fromJson(Map<String, Object?> json) =>
      StoredFileRef(id: Json.string(json, 'id'));
}

/// Saisie d'une pièce : type (création seulement), dates et fichier déjà
/// déposé sur le serveur.
class const CertificateInput({
  required final DateTime issuedOn,
  final String? typeId,
  final String reference = '',
  final DateTime? expiresOn,
  final String? storedFileId,
}) {
  Map<String, Object?> toBody() => {
    'issued_on': Formatters.isoDate(issuedOn),
    'expires_on': expiresOn == null ? null : Formatters.isoDate(expiresOn!),
    if (reference.isNotEmpty) 'reference': reference,
    'stored_file_id': ?storedFileId,
  };
}
