import '../../../../core/utils/json_reader.dart';
import 'certificate_subject.dart';

/// Un objet auquel rattacher une pièce, lu sur la ressource de son module
/// (lot, bail, mandat, tiers). Seuls les champs d'affichage sont gardés.
class const SubjectOption({
  required final CertificateSubject subject,
  required final String title,
  final String? detail,
}) {
  factory SubjectOption.unit(Map<String, Object?> json) => SubjectOption(
    subject: CertificateSubject(SubjectKind.unit, Json.string(json, 'id')),
    title: Json.string(json, 'reference'),
    detail: Json.string(Json.child(json, 'property'), 'name'),
  );

  factory SubjectOption.lease(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'main_unit');
    final tenants = [
      for (final tenant in Json.list(json['tenants'], 'tenants'))
        Json.string(Json.object(tenant, 'locataire'), 'display_name'),
    ];
    return SubjectOption(
      subject: CertificateSubject(SubjectKind.lease, Json.string(json, 'id')),
      title: Json.string(json, 'reference'),
      detail: [
        if (unit != null)
          '${Json.string(Json.child(unit, 'property'), 'name')} · ${Json.string(unit, 'reference')}',
        if (tenants.isNotEmpty) tenants.join(', '),
      ].join(' — '),
    );
  }

  factory SubjectOption.mandate(Map<String, Object?> json) => SubjectOption(
    subject: CertificateSubject(SubjectKind.mandate, Json.string(json, 'id')),
    title: Json.string(json, 'reference'),
    detail: Json.string(Json.child(json, 'mandant'), 'display_name'),
  );

  factory SubjectOption.party(Map<String, Object?> json) => SubjectOption(
    subject: CertificateSubject(SubjectKind.party, Json.string(json, 'id')),
    title: Json.string(json, 'display_name'),
  );

  static SubjectOption organization(String organization) => SubjectOption(
    subject: CertificateSubject(SubjectKind.organization, organization),
    title: 'Votre agence',
  );

  /// « Bail BL-2026-76772 » : le type d'objet puis son nom.
  String get short => subject.kind == SubjectKind.organization
      ? title
      : '${subject.kind.label} $title';

  String? get detailOrNull =>
      (detail == null || detail!.isEmpty) ? null : detail;
}
