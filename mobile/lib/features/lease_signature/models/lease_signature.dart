import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';

enum SignatureStatus() {
  pending,
  signed,
  refused,
  cancelled,
  expired,
  superseded;

  static SignatureStatus parse(String value) => switch (value) {
    'pending' => pending,
    'signed' => signed,
    'refused' => refused,
    'cancelled' => cancelled,
    'expired' => expired,
    'superseded' => superseded,
    _ => throw FormatException('Statut de signature inconnu : $value'),
  };
}

enum RefusalReason(final String code, final String label) {
  rentOrCharges('rent_or_charges', 'Loyer ou charges différents'),
  clauses('clauses', 'Clauses non acceptées'),
  other('other', 'Autre motif');

  static RefusalReason parse(String value) => values.firstWhere(
    (reason) => reason.code == value,
    orElse: () => throw FormatException('Motif de refus inconnu : $value'),
  );
}

/// Le PDF figé à l'envoi : `sha256` est ce que le serveur exige en retour à la
/// signature, pour prouver quel document la personne a eu sous les yeux.
class const SignatureDocument({
  required final String name,
  required final int sizeBytes,
  required final int? pages,
  required final String sha256,
}) {
  factory SignatureDocument.fromJson(Map<String, Object?> json) =>
      SignatureDocument(
        name: Json.string(json, 'name'),
        sizeBytes: Json.integer(json, 'size_bytes'),
        pages: Json.integerOrNull(json, 'pages'),
        sha256: Json.string(json, 'sha256'),
      );
}

/// Les faits du bail tels que le serveur les a figés à l'envoi.
class const LeaseFacts({
  required final String title,
  required final String? address,
  required final String landlordName,
  required final String tenantName,
  required final DateTime startsOn,
  required final int durationMonths,
  required final bool tacitRenewal,
  required final Money? rent,
  required final Money? deposit,
}) {
  factory LeaseFacts.fromJson(Map<String, Object?> json) => LeaseFacts(
    title: Json.string(json, 'title'),
    address: Json.stringOrNull(json, 'address'),
    landlordName: Json.string(json, 'landlord_name'),
    tenantName: Json.string(json, 'tenant_name'),
    startsOn: Json.day(json, 'starts_on'),
    durationMonths: Json.integer(json, 'duration_months'),
    tacitRenewal: Json.boolean(json, 'tacit_renewal'),
    rent: Money.fromJsonOrNull(json, 'rent'),
    deposit: Money.fromJsonOrNull(json, 'deposit'),
  );
}

/// `TenantSignatureRequestResource` : un document à signer (ou déjà décidé).
class const LeaseSignature({
  required final String id,
  required final SignatureStatus status,
  required final DateTime expiresAt,
  required final DateTime? signedAt,
  required final DateTime? refusedAt,
  required final RefusalReason? refusalReason,
  required final SignatureDocument document,
  required final String signerName,
  required final LeaseFacts facts,
}) {
  factory LeaseSignature.fromJson(Map<String, Object?> json) {
    final reason = Json.stringOrNull(json, 'refusal_reason');
    return LeaseSignature(
      id: Json.string(json, 'id'),
      status: SignatureStatus.parse(Json.string(json, 'status')),
      expiresAt: Json.date(json, 'expires_at'),
      signedAt: Json.dateOrNull(json, 'signed_at'),
      refusedAt: Json.dateOrNull(json, 'refused_at'),
      refusalReason: reason == null ? null : RefusalReason.parse(reason),
      document: SignatureDocument.fromJson(Json.child(json, 'document')),
      signerName: Json.string(Json.child(json, 'signer'), 'name'),
      facts: LeaseFacts.fromJson(Json.child(json, 'lease')),
    );
  }

  bool get isOpen => status == SignatureStatus.pending;
}

/// `TenantSignatureSummaryResource` : une ligne de la liste des documents.
class const LeaseSignatureSummary({
  required final String id,
  required final SignatureStatus status,
  required final DateTime createdAt,
}) {
  factory LeaseSignatureSummary.fromJson(Map<String, Object?> json) =>
      LeaseSignatureSummary(
        id: Json.string(json, 'id'),
        status: SignatureStatus.parse(Json.string(json, 'status')),
        createdAt: Json.date(json, 'created_at'),
      );
}

/// Ce que l'écran présente : le document demandé, ou rien à signer.
class const SignatureDesk(final LeaseSignature? signature) {}
