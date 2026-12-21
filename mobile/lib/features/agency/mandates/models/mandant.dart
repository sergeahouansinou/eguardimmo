import '../../../../core/models/address.dart';
import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'mandate_enums.dart';
import 'mandate_terms.dart';

enum MandantState(final String key, final String label) {
  active('active', 'Actif'),
  toRenew('to_renew', 'À renouveler'),
  suspended('suspended', 'Suspendu'),
  notice('notice', 'Préavis'),
  draft('draft', 'Brouillon'),
  ended('ended', 'Terminé');

  static MandantState parse(String key) =>
      parseKeyed(values, (value) => value.key, key, 'État de mandat');
}

String mandantTypeLabel(String type) => switch (type) {
  'individual' => 'Particulier',
  'civil_company' => 'Société civile',
  'joint_ownership' => 'Indivision',
  _ => 'Société',
};

class const MandantIdentity({
  required final String id,
  required final String displayName,
  required final String type,
  required final String? email,
  required final bool isArchived,
}) {
  factory MandantIdentity.fromJson(Map<String, Object?> json) =>
      MandantIdentity(
        id: Json.string(json, 'id'),
        displayName: Json.string(json, 'display_name'),
        type: Json.string(json, 'type'),
        email: Json.stringOrNull(json, 'email'),
        isArchived: Json.boolean(json, 'is_archived'),
      );

  String get typeText => mandantTypeLabel(type);
}

/// Ligne de la liste des mandants (module Reporting) : un seul mandat
/// principal, les montants sont ceux du serveur.
class const MandantRow({
  required final MandantIdentity mandant,
  required final MandantState state,
  required final String mainMandateId,
  required final String mainMandateReference,
  required final int runningMandates,
  required final int unitCount,
  required final Money monthlyRent,
  required final Money? payable,
  required final Money? debt,
}) {
  factory MandantRow.fromJson(Map<String, Object?> json) {
    final mandate = Json.child(json, 'mandate');
    return MandantRow(
      mandant: MandantIdentity.fromJson(Json.child(json, 'mandant')),
      state: MandantState.parse(Json.string(json, 'state')),
      mainMandateId: Json.string(mandate, 'id'),
      mainMandateReference: Json.string(mandate, 'reference'),
      runningMandates: Json.integer(json, 'running_mandate_count'),
      unitCount: Json.integer(json, 'unit_count'),
      monthlyRent: Money.fromJson(json, 'monthly_rent'),
      payable: Money.fromJsonOrNull(json, 'payable'),
      debt: Money.fromJsonOrNull(json, 'debt'),
    );
  }

  String get id => mandant.id;
}

class const MandantMandate({
  required final String id,
  required final String reference,
  required final MandantState state,
  required final DateTime startDate,
  required final DateTime endDate,
  required final int unitCount,
  required final String? feeText,
  required final int? payoutDay,
}) {
  factory MandantMandate.fromJson(Map<String, Object?> json) {
    final fee = Json.childOrNull(json, 'fee');
    return MandantMandate(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      state: MandantState.parse(Json.string(json, 'state')),
      startDate: Json.day(json, 'start_date'),
      endDate: Json.day(json, 'end_date'),
      unitCount: Json.integer(json, 'unit_count'),
      feeText: fee == null ? null : MandateFeeText.of(fee),
      payoutDay: Json.integerOrNull(json, 'payout_day'),
    );
  }
}

String payoutStatusLabel(String status) => switch (status) {
  'included' => 'Inclus dans un lot',
  'excluded' => 'Exclu',
  'pending' => 'En attente',
  'paid' => 'Payé',
  'failed' => 'Échoué',
  'returned' => 'Retourné',
  _ => 'Statut inconnu',
};

class const MandantPayout({
  required final String id,
  required final String batchNumber,
  required final String status,
  required final DateTime? executedOn,
  required final DateTime executionOn,
  required final Money net,
}) {
  factory MandantPayout.fromJson(Map<String, Object?> json) => MandantPayout(
    id: Json.string(json, 'id'),
    batchNumber: Json.string(Json.child(json, 'batch'), 'number'),
    status: Json.string(json, 'status'),
    executedOn: json['executed_on'] == null
        ? null
        : Json.day(json, 'executed_on'),
    executionOn: Json.day(json, 'execution_on'),
    net: Money.fromJson(json, 'net'),
  );
}

class const MandantOverview({
  required final MandantIdentity mandant,
  required final String? phone,
  required final Address? address,
  required final DateTime? since,
  required final String? ibanLast4,
  required final int unitCount,
  required final Money? payable,
  required final Money overdue,
  required final List<MandantMandate> mandates,
  required final List<MandantPayout> payouts,
}) {
  factory MandantOverview.fromJson(Map<String, Object?> json) {
    final mandant = Json.child(json, 'mandant');
    final payable = Json.childOrNull(json, 'payable');
    return MandantOverview(
      mandant: MandantIdentity.fromJson(mandant),
      phone: Json.stringOrNull(mandant, 'phone'),
      address: Address.fromJsonOrNull(mandant, 'address'),
      since: mandant['since'] == null ? null : Json.day(mandant, 'since'),
      ibanLast4: Json.stringOrNull(mandant, 'iban_last4'),
      unitCount: Json.integer(Json.child(json, 'counts'), 'units'),
      payable: payable == null ? null : Money.fromJson(payable, 'amount'),
      overdue: Money.fromJson(Json.child(json, 'overdue'), 'total'),
      mandates: [
        for (final mandate in Json.list(json['mandates'], 'mandats'))
          MandantMandate.fromJson(Json.object(mandate, 'mandat')),
      ],
      payouts: [
        for (final payout in Json.list(json['payouts'], 'reversements'))
          MandantPayout.fromJson(Json.object(payout, 'reversement')),
      ],
    );
  }
}
