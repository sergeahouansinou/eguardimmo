import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

enum InstallmentStatus(final String label, final String key) {
  upcoming('À venir', 'upcoming'),
  issued('Émise', 'issued'),
  partiallyPaid('Partiellement payée', 'partially_paid'),
  paid('Payée', 'paid'),
  cancelled('Annulée', 'cancelled');

  static InstallmentStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut d’échéance inconnu : $value'),
  );
}

enum PaymentMethod(final String label, final String key) {
  transfer('Virement', 'transfer'),
  cheque('Chèque', 'cheque'),
  cash('Espèces', 'cash'),
  directDebit('Prélèvement', 'direct_debit'),
  chargeCredit('Avoir de charges', 'charge_credit'),
  card('Carte', 'card');

  static PaymentMethod parse(String value) => values.firstWhere(
    (method) => method.key == value,
    orElse: () => throw FormatException('Moyen de paiement inconnu : $value'),
  );
}

class const DocumentRef({
  required final String id,
  required final String number,
  required final DateTime issuedOn,
}) {
  factory DocumentRef.fromJson(Map<String, Object?> json) => DocumentRef(
    id: Json.string(json, 'id'),
    number: Json.string(json, 'number'),
    issuedOn: Json.day(json, 'issued_on'),
  );
}

class const TenantInstallment({
  required final String id,
  required final String leaseId,
  required final String leaseReference,
  required final DateTime periodStart,
  required final DateTime periodEnd,
  required final DateTime dueDate,
  required final InstallmentStatus status,
  required final bool isOverdue,
  required final Money total,
  final Money? outstanding,
  final DocumentRef? notice,
  final DocumentRef? receipt,
}) {
  factory TenantInstallment.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final period = Json.child(json, 'period');
    final notice = Json.childOrNull(json, 'notice');
    final receipt = Json.childOrNull(json, 'receipt');
    return TenantInstallment(
      id: Json.string(json, 'id'),
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.stringOrNull(lease, 'reference') ?? 'Bail',
      periodStart: Json.day(period, 'start'),
      periodEnd: Json.day(period, 'end'),
      dueDate: Json.day(json, 'due_date'),
      status: InstallmentStatus.parse(Json.string(json, 'status')),
      isOverdue: Json.boolean(json, 'is_overdue'),
      total: Money.fromJson(Json.child(json, 'amounts'), 'total'),
      outstanding: Money.fromJsonOrNull(json, 'outstanding'),
      notice: notice == null ? null : DocumentRef.fromJson(notice),
      receipt: receipt == null ? null : DocumentRef.fromJson(receipt),
    );
  }
}

class const TenantPayment({
  required final String id,
  required final String leaseId,
  required final PaymentMethod method,
  required final Money amount,
  required final DateTime receivedOn,
  required final bool cancelled,
  final String? reference,
  final String? note,
}) {
  factory TenantPayment.fromJson(Map<String, Object?> json) => TenantPayment(
    id: Json.string(json, 'id'),
    leaseId: Json.string(json, 'lease_id'),
    method: PaymentMethod.parse(Json.string(json, 'method')),
    amount: Money.fromJson(json, 'amount'),
    receivedOn: Json.day(json, 'received_on'),
    cancelled: Json.string(json, 'status') == 'cancelled',
    reference: Json.stringOrNull(json, 'reference'),
    note: Json.stringOrNull(json, 'note'),
  );
}

enum TenantAccessStatus(final String label) {
  none('Aucun accès'),
  invited('Invitation envoyée'),
  linked('Compte relié');

  static TenantAccessStatus parse(String value) => switch (value) {
    'none' => none,
    'invited' => invited,
    'linked' => linked,
    _ => throw FormatException('État d’accès inconnu : $value'),
  };
}

class const TenantAccess({
  required final TenantAccessStatus status,
  final String? emailHint,
  final DateTime? expiresAt,
  final DateTime? linkedAt,
}) {
  factory TenantAccess.fromJson(Map<String, Object?> json) => TenantAccess(
    status: TenantAccessStatus.parse(Json.string(json, 'status')),
    emailHint: Json.stringOrNull(json, 'email_hint'),
    expiresAt: Json.dateOrNull(json, 'expires_at'),
    linkedAt: Json.dateOrNull(json, 'linked_at'),
  );
}
