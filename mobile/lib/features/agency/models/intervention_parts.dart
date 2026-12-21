import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';
import '../maintenance/detail/models/event_kind.dart';
import '../maintenance/detail/models/quote_line.dart';

export '../maintenance/detail/models/event_kind.dart';
export '../maintenance/detail/models/quote_line.dart';

enum QuoteStatus(final String label, final String key) {
  received('Reçu', 'received'),
  submitted('Soumis', 'submitted'),
  accepted('Accepté', 'accepted'),
  refused('Refusé', 'refused'),
  expired('Expiré', 'expired'),
  superseded('Remplacé', 'superseded');

  static QuoteStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut de devis inconnu : $value'),
  );

  bool get acceptable => this == received || this == submitted;
}

enum ApprovalStatus(final String label, final String key) {
  pending('En attente', 'pending'),
  accepted('Accordée', 'accepted'),
  refused('Refusée', 'refused'),
  question('Question posée', 'question'),
  expired('Expirée', 'expired'),
  withdrawn('Retirée', 'withdrawn');

  static ApprovalStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () =>
        throw FormatException('Statut de demande d’accord inconnu : $value'),
  );

  bool get isOpen => this == pending || this == question;
}

class const InterventionQuote({
  required final String id,
  required final String reference,
  required final QuoteStatus status,
  required final DateTime issuedOn,
  required final Money totalGross,
  final DateTime? validUntil,
  final String? message,
  final QuoteKind kind = QuoteKind.initial,
  final String? supplierPartyId,
  final String? supplierName,
  final DateTime? proposedOn,
  final Money? totalNet,
  final Money? totalTax,
  final List<QuoteLine> lines = const [],
}) {
  factory InterventionQuote.fromJson(Map<String, Object?> json) =>
      InterventionQuote(
        id: Json.string(json, 'id'),
        reference: Json.string(json, 'reference'),
        status: QuoteStatus.parse(Json.string(json, 'status')),
        kind: QuoteKind.parse(Json.string(json, 'kind')),
        supplierPartyId: Json.stringOrNull(json, 'supplier_party_id'),
        supplierName: Json.stringOrNull(json, 'supplier_name'),
        issuedOn: Json.day(json, 'issued_on'),
        validUntil: json['valid_until'] == null
            ? null
            : Json.day(json, 'valid_until'),
        proposedOn: json['proposed_on'] == null
            ? null
            : Json.day(json, 'proposed_on'),
        message: Json.stringOrNull(json, 'message'),
        totalNet: Money.fromJsonOrNull(json, 'total_net'),
        totalTax: Money.fromJsonOrNull(json, 'total_tax'),
        totalGross: Money.fromJson(json, 'total_gross'),
        lines: json['lines'] == null
            ? const []
            : [
                for (final line in Json.list(json['lines'], 'lines'))
                  QuoteLine.fromJson(Json.object(line, 'lines')),
              ],
      );
}

class const InterventionApproval({
  required final String id,
  required final ApprovalStatus status,
  required final Money amount,
  required final Money ceiling,
  required final DateTime decideBefore,
  final String? quoteId,
  final DateTime? decidedAt,
  final String? comment,
  final String? proofFileId,
}) {
  factory InterventionApproval.fromJson(Map<String, Object?> json) =>
      InterventionApproval(
        id: Json.string(json, 'id'),
        quoteId: Json.stringOrNull(json, 'quote_id'),
        status: ApprovalStatus.parse(Json.string(json, 'status')),
        amount: Money.fromJson(json, 'amount'),
        ceiling: Money.fromJson(json, 'ceiling_amount'),
        decideBefore: Json.date(json, 'decide_before'),
        decidedAt: Json.dateOrNull(json, 'decided_at'),
        comment: Json.stringOrNull(json, 'comment'),
        proofFileId: Json.stringOrNull(json, 'proof_file_id'),
      );
}

enum EventActor(final String label, final String key) {
  team('Équipe', 'team'),
  owner('Propriétaire', 'owner'),
  tenant('Locataire', 'tenant'),
  system('Système', 'system');

  static EventActor parse(String value) => values.firstWhere(
    (actor) => actor.key == value,
    orElse: () => throw FormatException('Acteur inconnu : $value'),
  );
}

class const InterventionEvent({
  required final String id,
  required final EventKind kind,
  required final EventActor actor,
  required final String text,
  required final DateTime createdAt,
  required final bool visibleToOwner,
  required final bool visibleToTenant,
}) {
  factory InterventionEvent.fromJson(Map<String, Object?> json) =>
      InterventionEvent(
        id: Json.string(json, 'id'),
        kind: EventKind.parse(Json.string(json, 'kind')),
        actor: EventActor.parse(Json.string(json, 'actor_kind')),
        text: Json.string(json, 'text'),
        createdAt: Json.date(json, 'created_at'),
        visibleToOwner: Json.boolean(json, 'visible_to_owner'),
        visibleToTenant: Json.boolean(json, 'visible_to_tenant'),
      );
}

enum FileKind(final String key, final String label) {
  photoBefore('photo_before', 'Photo avant'),
  photoAfter('photo_after', 'Photo après'),
  quote('quote', 'Devis'),
  invoice('invoice', 'Facture'),
  report('report', 'Rapport'),
  proof('proof', 'Preuve d’accord'),
  other('other', 'Autre pièce');

  static FileKind? tryParse(String value) {
    for (final kind in values) {
      if (kind.key == value) return kind;
    }
    return null;
  }
}

class const InterventionFile({
  required final String id,
  required final String kind,
  final DateTime? createdAt,
  final bool visibleToOwner = false,
  final bool visibleToTenant = false,
  final EventActor? uploadedBy,
  final String? name,
  final String? mimeType,
  final int? sizeBytes,
}) {
  static const proofKind = 'proof';

  factory InterventionFile.fromJson(Map<String, Object?> json) {
    final uploader = Json.stringOrNull(json, 'uploaded_by_kind');
    return InterventionFile(
      id: Json.string(json, 'id'),
      kind: Json.string(json, 'kind'),
      createdAt: Json.dateOrNull(json, 'created_at'),
      visibleToOwner: json['visible_to_owner'] == true,
      visibleToTenant: json['visible_to_tenant'] == true,
      uploadedBy: uploader == null ? null : EventActor.parse(uploader),
      name: Json.stringOrNull(json, 'name'),
      mimeType: Json.stringOrNull(json, 'mime_type'),
      sizeBytes: Json.integerOrNull(json, 'size_bytes'),
    );
  }

  bool get isProof => kind == proofKind;

  FileKind? get fileKind => FileKind.tryParse(kind);

  bool get isImage => (mimeType ?? '').startsWith('image/');

  bool get isPdf => mimeType == 'application/pdf';
}
