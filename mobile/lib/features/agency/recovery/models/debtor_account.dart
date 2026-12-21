import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'debt_row.dart';

class const PaymentSummary({
  required final DateTime receivedOn,
  final Money? amount,
  final String? method,
}) {
  factory PaymentSummary.fromJson(Map<String, Object?> json) => PaymentSummary(
    receivedOn: Json.day(json, 'received_on'),
    amount: Money.fromJsonOrNull(json, 'amount'),
    method: Json.stringOrNull(json, 'method'),
  );

  static PaymentSummary? maybe(Map<String, Object?> json, String key) {
    final child = Json.childOrNull(json, key);
    return child == null ? null : PaymentSummary.fromJson(child);
  }
}

class const NextInstallment({
  required final DateTime dueDate,
  final Money? amount,
}) {
  factory NextInstallment.fromJson(Map<String, Object?> json) =>
      NextInstallment(
        dueDate: Json.day(json, 'due_date'),
        amount: Money.fromJsonOrNull(json, 'amount'),
      );

  static NextInstallment? maybe(Map<String, Object?> json, String key) {
    final child = Json.childOrNull(json, key);
    return child == null ? null : NextInstallment.fromJson(child);
  }
}

class const OnTime({required final int onTime, required final int total}) {
  factory OnTime.fromJson(Map<String, Object?> json) => OnTime(
    onTime: Json.integer(json, 'on_time'),
    total: Json.integer(json, 'total'),
  );
}

class const Receivable({
  required final String itemId,
  required final bool isInvoice,
  required final DateTime dueDate,
  required final int daysOverdue,
  required final Money total,
  required final Money outstanding,
  final String? reference,
  final DateTime? periodStart,
  final DateTime? periodEnd,
  final Money? rent,
  final Money? charges,
}) {
  factory Receivable.fromJson(Map<String, Object?> json) {
    final period = Json.childOrNull(json, 'period');
    return Receivable(
      itemId: Json.string(json, 'item_id'),
      isInvoice: Json.string(json, 'type') == 'invoice',
      reference: Json.stringOrNull(json, 'reference'),
      periodStart: period == null ? null : Json.day(period, 'start'),
      periodEnd: period == null ? null : Json.day(period, 'end'),
      dueDate: Json.day(json, 'due_date'),
      daysOverdue: Json.integer(json, 'days_overdue'),
      total: Money.fromJson(json, 'total'),
      outstanding: Money.fromJson(json, 'outstanding'),
      rent: Money.fromJsonOrNull(json, 'rent'),
      charges: Money.fromJsonOrNull(json, 'charges'),
    );
  }
}

enum DebtTimelineKind() {
  due,
  act,
  reminder,
}

class const DebtTimelineEntry({
  required final DebtTimelineKind kind,
  required final DateTime date,
  required final String type,
  final Money? amount,
  final String? note,
  final String? reference,
  final String? author,
}) {
  factory DebtTimelineEntry.fromJson(Map<String, Object?> json) =>
      DebtTimelineEntry(
        kind: switch (Json.string(json, 'kind')) {
          'due' => DebtTimelineKind.due,
          'act' => DebtTimelineKind.act,
          'reminder' => DebtTimelineKind.reminder,
          final other => throw FormatException(
            'Entrée de chronologie inconnue : $other',
          ),
        },
        date: Json.day(json, 'date'),
        type: Json.string(json, 'type'),
        amount: Money.fromJsonOrNull(json, 'amount'),
        note: Json.stringOrNull(json, 'note'),
        reference: Json.stringOrNull(json, 'reference'),
        author: Json.stringOrNull(json, 'author'),
      );
}

class const DebtorLease({
  required final DebtRow row,
  required final List<Receivable> receivables,
  required final List<DebtTimelineEntry> timeline,
  required final Money depositHeld,
  required final OnTime onTime,
  final Money? rent,
  final Money? charges,
  final PaymentSummary? lastPayment,
  final NextInstallment? nextInstallment,
}) {
  factory DebtorLease.fromJson(Map<String, Object?> json) {
    final split = Json.childOrNull(json, 'rent');
    return DebtorLease(
      row: DebtRow.fromJson(json),
      receivables: [
        for (final item in Json.list(json['receivables'], 'receivables'))
          Receivable.fromJson(Json.object(item, 'créance')),
      ],
      timeline: [
        for (final entry in Json.list(json['timeline'], 'timeline'))
          DebtTimelineEntry.fromJson(Json.object(entry, 'entrée')),
      ],
      depositHeld: Money.fromJson(json, 'deposit_held'),
      onTime: OnTime.fromJson(Json.child(json, 'on_time')),
      rent: split == null ? null : Money.fromJson(split, 'rent'),
      charges: split == null ? null : Money.fromJson(split, 'charges'),
      lastPayment: PaymentSummary.maybe(json, 'last_payment'),
      nextInstallment: NextInstallment.maybe(json, 'next_installment'),
    );
  }
}

/// Dette détaillée d'un locataire : un bloc par bail, chacun avec ses
/// créances, sa chronologie (échéances, relances, diligences) et son état.
class const DebtorAccount({
  required final String partyId,
  required final String partyName,
  required final bool hasAccount,
  required final Money balanceDue,
  required final OnTime onTime,
  required final List<DebtorLease> leases,
  final DateTime? tenantSince,
  final DateTime? oldestDueDate,
  final int? daysOverdue,
  final PaymentSummary? lastPayment,
  final NextInstallment? nextInstallment,
}) {
  factory DebtorAccount.fromJson(Map<String, Object?> json) {
    final party = Json.child(json, 'party');
    return DebtorAccount(
      partyId: Json.string(party, 'id'),
      partyName: Json.stringOrNull(party, 'name') ?? 'Locataire non renseigné',
      hasAccount: Json.boolean(json, 'has_account'),
      tenantSince: json['tenant_since'] == null
          ? null
          : Json.day(json, 'tenant_since'),
      balanceDue: Money.fromJson(json, 'balance_due'),
      oldestDueDate: json['oldest_due_date'] == null
          ? null
          : Json.day(json, 'oldest_due_date'),
      daysOverdue: Json.integerOrNull(json, 'days_overdue'),
      lastPayment: PaymentSummary.maybe(json, 'last_payment'),
      nextInstallment: NextInstallment.maybe(json, 'next_installment'),
      onTime: OnTime.fromJson(Json.child(json, 'on_time')),
      leases: [
        for (final lease in Json.list(json['leases'], 'leases'))
          DebtorLease.fromJson(Json.object(lease, 'bail')),
      ],
    );
  }

  bool get inDebt => !balanceDue.isZero;
}
