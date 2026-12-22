import '../../../core/utils/json_reader.dart';
import 'pro_enums.dart';

class const ProIssue({
  required final String title,
  required final String detail,
}) {
  factory ProIssue.fromJson(Map<String, Object?> json) => ProIssue(
    title: Json.string(json, 'title'),
    detail: Json.string(json, 'detail'),
  );
}

/// Demande d'espace professionnel (`/organization-applications`). Les pièces
/// ne sont jamais renvoyées : seule leur présence l'est.
class const ProApplication({
  required final String id,
  required final ProStatus status,
  required final ProKind kind,
  required final String firstName,
  required final String lastName,
  required final String name,
  required final String email,
  required final ProSector sector,
  required final String? sectorOther,
  required final String siren,
  required final String? siret,
  required final String phone,
  required final String addressLine,
  required final String postalCode,
  required final String city,
  required final String? professionalCardNumber,
  required final VatRegime vatRegime,
  required final Set<ProDocument> documents,
  required final List<ProIssue> issues,
  required final DateTime submittedAt,
  required final DateTime? reviewedAt,
  required final String? organizationId,
  required final DateTime? trialEndsAt,
}) {
  factory ProApplication.fromJson(Map<String, Object?> json) {
    final address = Json.child(json, 'address');
    final documents = Json.child(json, 'documents');
    return ProApplication(
      id: Json.string(json, 'id'),
      status: ProStatus.parse(Json.string(json, 'status')),
      kind: ProKind.parse(Json.string(json, 'kind')),
      firstName: Json.string(json, 'first_name'),
      lastName: Json.string(json, 'last_name'),
      name: Json.string(json, 'name'),
      email: Json.string(json, 'email'),
      sector: ProSector.parse(Json.string(json, 'sector')),
      sectorOther: Json.stringOrNull(json, 'sector_other'),
      siren: Json.string(json, 'siren'),
      siret: Json.stringOrNull(json, 'siret'),
      phone: Json.string(json, 'phone'),
      addressLine: Json.string(address, 'line1'),
      postalCode: Json.string(address, 'postal_code'),
      city: Json.string(address, 'city'),
      professionalCardNumber: Json.stringOrNull(
        json,
        'professional_card_number',
      ),
      vatRegime: VatRegime.parse(Json.string(json, 'vat_regime')),
      documents: {
        for (final document in ProDocument.values)
          if (Json.boolean(documents, document.wire)) document,
      },
      issues: [
        for (final issue in Json.list(json['issues'], 'issues'))
          ProIssue.fromJson(Json.object(issue, 'issues')),
      ],
      submittedAt: Json.date(json, 'submitted_at'),
      reviewedAt: Json.dateOrNull(json, 'reviewed_at'),
      organizationId: Json.stringOrNull(json, 'organization_id'),
      trialEndsAt: Json.dateOrNull(json, 'trial_ends_at'),
    );
  }

  bool get isPending => status == ProStatus.pending;
  bool get isRejected => status == ProStatus.rejected;
  bool get isApproved => status == ProStatus.approved;
}
