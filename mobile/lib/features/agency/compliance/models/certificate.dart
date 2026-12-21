import '../../../../core/utils/json_reader.dart';
import 'certificate_state.dart';
import 'certificate_subject.dart';

class const CertificateTypeRef({
  required final String id,
  required final String key,
  required final String label,
  final String? semanticKey,
}) {
  factory CertificateTypeRef.fromJson(Map<String, Object?> json) =>
      CertificateTypeRef(
        id: Json.string(json, 'id'),
        key: Json.string(json, 'key'),
        label: Json.string(json, 'label'),
        semanticKey: Json.stringOrNull(json, 'semantic_key'),
      );
}

class const Issuer({required final String id, final String? name}) {
  factory Issuer.fromJson(Map<String, Object?> json) => Issuer(
    id: Json.string(json, 'id'),
    name: Json.stringOrNull(json, 'name'),
  );
}

class const Certificate({
  required final String id,
  required final CertificateSubject subject,
  required final CertificateTypeRef type,
  required final DateTime issuedOn,
  required final CertificateState state,
  required final Map<String, Object?> values,
  final String? reference,
  final Issuer? issuer,
  final DateTime? expiresOn,
  final String? storedFileId,
  final String? replacesId,
  final String? replacedById,
}) {
  factory Certificate.fromJson(Map<String, Object?> json) {
    final subject = Json.child(json, 'subject');
    return Certificate(
      id: Json.string(json, 'id'),
      subject: CertificateSubject(
        SubjectKind.parse(Json.string(subject, 'type')),
        Json.string(subject, 'id'),
      ),
      type: CertificateTypeRef.fromJson(Json.child(json, 'type')),
      reference: Json.stringOrNull(json, 'reference'),
      issuer: switch (Json.childOrNull(json, 'issuer')) {
        final issuer? => Issuer.fromJson(issuer),
        null => null,
      },
      issuedOn: Json.day(json, 'issued_on'),
      expiresOn: json['expires_on'] == null
          ? null
          : Json.day(json, 'expires_on'),
      state: CertificateState.parse(Json.string(json, 'state')),
      values: Json.child(json, 'values'),
      storedFileId: Json.stringOrNull(json, 'stored_file_id'),
      replacesId: Json.stringOrNull(json, 'replaces_id'),
      replacedById: Json.stringOrNull(json, 'replaced_by_id'),
    );
  }

  bool get isCurrent => replacedById == null;

  @override
  bool operator ==(Object other) => other is Certificate && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
