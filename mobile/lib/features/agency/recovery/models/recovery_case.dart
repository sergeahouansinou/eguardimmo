import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'recovery_enums.dart';

class const CaseItem({
  required final String id,
  required final String itemId,
  required final bool isInvoice,
  required final DateTime dueDate,
  required final Money total,
  required final Money amountDueAtInclusion,
  required final DateTime includedAt,
  final String? reference,
  final DateTime? periodStart,
  final DateTime? periodEnd,
  final Money? outstanding,
  final DateTime? removedAt,
}) {
  factory CaseItem.fromJson(Map<String, Object?> json) {
    final period = Json.childOrNull(json, 'period');
    return CaseItem(
      id: Json.string(json, 'id'),
      itemId: Json.string(json, 'item_id'),
      isInvoice: Json.string(json, 'type') == 'invoice',
      reference: Json.stringOrNull(json, 'reference'),
      periodStart: period == null ? null : Json.day(period, 'start'),
      periodEnd: period == null ? null : Json.day(period, 'end'),
      dueDate: Json.day(json, 'due_date'),
      total: Money.fromJson(json, 'total'),
      amountDueAtInclusion: Money.fromJson(json, 'amount_due_at_inclusion'),
      outstanding: Money.fromJsonOrNull(json, 'outstanding'),
      includedAt: Json.date(json, 'included_at'),
      removedAt: Json.dateOrNull(json, 'removed_at'),
    );
  }

  bool get isOpen => removedAt == null;
}

class const BundleRef({
  required final String id,
  required final String number,
  required final DateTime generatedOn,
  required final Money totalDue,
  required final int pieces,
  final int? transmissions,
}) {
  factory BundleRef.fromJson(Map<String, Object?> json) => BundleRef(
    id: Json.string(json, 'id'),
    number: Json.string(json, 'number'),
    generatedOn: Json.day(json, 'generated_on'),
    totalDue: Money.fromJson(json, 'total_due'),
    pieces: Json.integer(json, 'pieces_count'),
    transmissions: Json.integerOrNull(json, 'transmissions_count'),
  );
}

class const RecoveryCase({
  required final String id,
  required final String number,
  required final CaseStatus status,
  required final String leaseId,
  required final String debtorId,
  required final DateTime openedOn,
  required final int itemsCount,
  required final Money outstanding,
  final String? leaseReference,
  final String? debtorName,
  final DateTime? closedOn,
  final String? statusReason,
  final List<CaseItem> items = const [],
  final List<BundleRef> bundles = const [],
}) {
  factory RecoveryCase.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final debtor = Json.child(json, 'debtor');
    return RecoveryCase(
      id: Json.string(json, 'id'),
      number: Json.string(json, 'number'),
      status: CaseStatus.parse(Json.string(json, 'status')),
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.stringOrNull(lease, 'reference'),
      debtorId: Json.string(debtor, 'id'),
      debtorName: Json.stringOrNull(debtor, 'name'),
      openedOn: Json.day(json, 'opened_on'),
      closedOn: json['closed_on'] == null ? null : Json.day(json, 'closed_on'),
      statusReason: Json.stringOrNull(json, 'status_reason'),
      itemsCount: Json.integer(json, 'items_count'),
      outstanding: Money.fromJson(json, 'outstanding'),
      items: [
        for (final item in _list(json, 'items'))
          CaseItem.fromJson(Json.object(item, 'créance')),
      ],
      bundles: [
        for (final bundle in _list(json, 'bundles'))
          BundleRef.fromJson(Json.object(bundle, 'envoi')),
      ],
    );
  }

  static List<Object?> _list(Map<String, Object?> json, String key) =>
      json[key] == null ? const [] : Json.list(json[key], key);

  List<CaseItem> get openItems => [
    for (final item in items)
      if (item.isOpen) item,
  ];
}

class const RecoveryAct({
  required final String id,
  required final ActType type,
  required final DateTime performedOn,
  required final DateTime createdAt,
  final String? reference,
  final String? note,
}) {
  factory RecoveryAct.fromJson(Map<String, Object?> json) => RecoveryAct(
    id: Json.string(json, 'id'),
    type: ActType.parse(Json.string(json, 'type')),
    performedOn: Json.day(json, 'performed_on'),
    createdAt: Json.date(json, 'created_at'),
    reference: Json.stringOrNull(json, 'reference'),
    note: Json.stringOrNull(json, 'note'),
  );
}

enum TransmissionState(final String label) {
  active('Lien actif'),
  expired('Lien expiré'),
  revoked('Lien révoqué');

  static TransmissionState parse(String value) => switch (value) {
    'active' => active,
    'expired' => expired,
    'revoked' => revoked,
    _ => throw FormatException('État de transmission inconnu : $value'),
  };
}

class const Transmission({
  required final String id,
  required final String recipientEmail,
  required final TransmissionState state,
  required final DateTime expiresAt,
  required final int downloadCount,
  final DateTime? sentAt,
  final DateTime? firstDownloadedAt,
}) {
  factory Transmission.fromJson(Map<String, Object?> json) => Transmission(
    id: Json.string(json, 'id'),
    recipientEmail:
        Json.stringOrNull(Json.child(json, 'recipient'), 'email') ?? '',
    state: TransmissionState.parse(Json.string(json, 'state')),
    expiresAt: Json.date(json, 'expires_at'),
    sentAt: Json.dateOrNull(json, 'sent_at'),
    firstDownloadedAt: Json.dateOrNull(json, 'first_downloaded_at'),
    downloadCount: Json.integer(json, 'download_count'),
  );
}

class const BundlePiece({
  required final String label,
  required final String fileName,
  final String? number,
}) {
  factory BundlePiece.fromJson(Map<String, Object?> json) => BundlePiece(
    label: Json.string(json, 'label'),
    number: Json.stringOrNull(json, 'number'),
    fileName: Json.string(json, 'file_name'),
  );
}

class const Bundle({
  required final String id,
  required final String number,
  required final DateTime generatedOn,
  required final int sizeBytes,
  required final Money totalDue,
  required final List<Transmission> transmissions,
  final List<BundlePiece> pieces = const [],
}) {
  factory Bundle.fromJson(Map<String, Object?> json) => Bundle(
    id: Json.string(json, 'id'),
    number: Json.string(json, 'number'),
    generatedOn: Json.day(json, 'generated_on'),
    sizeBytes: Json.integer(json, 'size_bytes'),
    totalDue: Money.fromJson(json, 'total_due'),
    pieces: [
      for (final piece
          in json['pieces'] == null
              ? const <Object?>[]
              : Json.list(json['pieces'], 'pieces'))
        BundlePiece.fromJson(Json.object(piece, 'pièce')),
    ],
    transmissions: [
      for (final entry
          in json['transmissions'] == null
              ? const <Object?>[]
              : Json.list(json['transmissions'], 'transmissions'))
        Transmission.fromJson(Json.object(entry, 'transmission')),
    ],
  );
}

/// Résultat d'un envoi de relance pour un bail et un locataire.
class const ReminderResult({
  required final String leaseId,
  required final String partyId,
  required final ReminderOutcome outcome,
}) {
  factory ReminderResult.fromJson(Map<String, Object?> json) => ReminderResult(
    leaseId: Json.string(json, 'lease_id'),
    partyId: Json.string(json, 'party_id'),
    outcome: ReminderOutcome.parse(Json.string(json, 'status')),
  );
}
