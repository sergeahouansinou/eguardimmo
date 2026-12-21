import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'invoice_enums.dart';

/// Ligne de `GET /invoices/overview` : pièce avec le nom du destinataire, la
/// désignation de sa première ligne et l'état calculé par le serveur.
class const InvoiceRow({
  required final String id,
  required final InvoiceKind kind,
  required final String recipientId,
  required final bool recipientIsMandant,
  required final Money totalNet,
  required final Money totalGross,
  required final InvoiceStatus status,
  required final InvoiceState state,
  required final int lockVersion,
  final String? number,
  final String? recipientName,
  final String? subject,
  final DateTime? issuedOn,
  final DateTime? dueOn,
  final Money? outstanding,
  final DateTime? sentAt,
}) {
  factory InvoiceRow.fromJson(Map<String, Object?> json) {
    final recipient = Json.child(json, 'recipient');
    return InvoiceRow(
      id: Json.string(json, 'id'),
      kind: InvoiceKind.parse(Json.string(json, 'kind')),
      number: Json.stringOrNull(json, 'number'),
      recipientId: Json.string(recipient, 'id'),
      recipientName: Json.stringOrNull(recipient, 'name'),
      recipientIsMandant: Json.boolean(recipient, 'is_mandant'),
      subject: Json.stringOrNull(json, 'subject'),
      issuedOn: json['issued_on'] == null ? null : Json.day(json, 'issued_on'),
      dueOn: json['due_on'] == null ? null : Json.day(json, 'due_on'),
      totalNet: Money.fromJson(json, 'total_net'),
      totalGross: Money.fromJson(json, 'total_gross'),
      outstanding: Money.fromJsonOrNull(json, 'outstanding'),
      status: InvoiceStatus.parse(Json.string(json, 'status')),
      state: InvoiceState.parse(Json.string(json, 'state')),
      sentAt: Json.dateOrNull(json, 'sent_at'),
      lockVersion: Json.integer(json, 'lock_version'),
    );
  }

  bool get isCreditNote => kind == InvoiceKind.creditNote;

  bool get isDraft => status == InvoiceStatus.draft;

  String get title => number ?? (isDraft ? 'Brouillon' : kind.label);

  String get recipientLabel => recipientName ?? 'Destinataire non renseigné';

  String get statusLabel =>
      state == InvoiceState.sent && !isCreditNote ? status.label : state.label;
}
