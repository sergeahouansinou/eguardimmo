import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'recovery_enums.dart';

class const DebtUnit({
  required final String id,
  required final String reference,
  required final String propertyName,
  final String? city,
}) {
  factory DebtUnit.fromJson(Map<String, Object?> json) {
    final address = Json.childOrNull(json, 'address');
    return DebtUnit(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      propertyName: Json.string(Json.child(json, 'property'), 'name'),
      city: address == null ? null : Json.stringOrNull(address, 'city'),
    );
  }

  String get label => '$propertyName · $reference';
}

class const DebtCaseRef({
  required final String id,
  required final String number,
  final CaseStatus? status,
  final DateTime? closedOn,
}) {
  factory DebtCaseRef.fromJson(Map<String, Object?> json) {
    final status = Json.stringOrNull(json, 'status');
    return DebtCaseRef(
      id: Json.string(json, 'id'),
      number: Json.string(json, 'number'),
      status: status == null ? null : CaseStatus.parse(status),
      closedOn: json['closed_on'] == null ? null : Json.day(json, 'closed_on'),
    );
  }
}

/// Une dette : un locataire sur un bail, avec le suivi de ses relances.
class const DebtRow({
  required final String partyId,
  required final String partyName,
  required final String leaseId,
  required final String leaseReference,
  required final Money outstanding,
  required final int items,
  required final bool hasAccount,
  required final int remindersCount,
  final DebtUnit? unit,
  final String? mandantName,
  final DateTime? oldestDueDate,
  final int? daysOverdue,
  final DateTime? lastReminderOn,
  final NextStep? nextStep,
  final DebtCaseRef? recoveryCase,
}) {
  factory DebtRow.fromJson(Map<String, Object?> json) {
    final party = Json.child(json, 'party');
    final lease = Json.child(json, 'lease');
    final unit = Json.childOrNull(json, 'unit');
    final mandant = Json.childOrNull(json, 'mandant');
    final reminders = Json.child(json, 'reminders');
    final recoveryCase = Json.childOrNull(json, 'case');
    final step = Json.stringOrNull(json, 'next_step');
    return DebtRow(
      partyId: Json.string(party, 'id'),
      partyName: Json.stringOrNull(party, 'name') ?? 'Locataire non renseigné',
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.stringOrNull(lease, 'reference') ?? 'Bail',
      unit: unit == null ? null : DebtUnit.fromJson(unit),
      mandantName: mandant == null ? null : Json.stringOrNull(mandant, 'name'),
      outstanding: Money.fromJson(json, 'outstanding'),
      items: Json.integer(json, 'items'),
      oldestDueDate: json['oldest_due_date'] == null
          ? null
          : Json.day(json, 'oldest_due_date'),
      daysOverdue: Json.integerOrNull(json, 'days_overdue'),
      hasAccount: Json.boolean(json, 'has_account'),
      remindersCount: Json.integer(reminders, 'count'),
      lastReminderOn: reminders['last_on'] == null
          ? null
          : Json.day(reminders, 'last_on'),
      nextStep: step == null ? null : NextStep.parse(step),
      recoveryCase: recoveryCase == null
          ? null
          : DebtCaseRef.fromJson(recoveryCase),
    );
  }
}

class const AgeBucket({
  required final String key,
  required final Money outstanding,
  required final int items,
}) {
  factory AgeBucket.fromJson(Map<String, Object?> json) => AgeBucket(
    key: Json.string(json, 'bucket'),
    outstanding: Money.fromJson(json, 'outstanding'),
    items: Json.integer(json, 'items'),
  );

  String get label => switch (key) {
    '0_30' => '0 à 30 jours',
    '31_60' => '31 à 60 jours',
    '31_90' => '31 à 90 jours',
    '61_90' => '61 à 90 jours',
    'over_90' => 'Plus de 90 jours',
    _ => key,
  };
}

class const DebtSummary({
  required final Money total,
  required final int debts,
  required final int tenants,
  required final List<AgeBucket> buckets,
}) {
  factory DebtSummary.fromJson(Map<String, Object?> json) => DebtSummary(
    total: Money.fromJson(json, 'total'),
    debts: Json.integer(json, 'debts'),
    tenants: Json.integer(json, 'tenants'),
    buckets: [
      for (final bucket in Json.list(json['buckets'], 'buckets'))
        AgeBucket.fromJson(Json.object(bucket, 'tranche')),
    ],
  );
}

class const DebtBook({
  required final List<DebtRow> rows,
  required final Map<DebtTab, int> tabs,
  required final DebtSummary summary,
}) {}
