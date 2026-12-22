import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';

class const MandateEndRequest({
  required final String id,
  required final String status,
  required final DateTime requestedAt,
  final String? reason,
}) {
  factory MandateEndRequest.fromJson(Map<String, Object?> json) =>
      MandateEndRequest(
        id: Json.string(json, 'id'),
        status: Json.string(json, 'status'),
        requestedAt: Json.date(json, 'requested_at'),
        reason: Json.stringOrNull(json, 'reason'),
      );

  bool get pending => status == 'pending';
}

class const MandateTerms({
  required final String feeKind,
  required final String feeTaxMode,
  required final int payoutDay,
  final int? feeBasisPoints,
  final Money? feeFlatAmount,
}) {
  factory MandateTerms.fromJson(Map<String, Object?> json) => MandateTerms(
    feeKind: Json.string(json, 'fee_kind'),
    feeTaxMode: Json.string(json, 'fee_tax_mode'),
    payoutDay: Json.integer(json, 'payout_day'),
    feeBasisPoints: Json.integerOrNull(json, 'fee_basis_points'),
    feeFlatAmount: Money.fromJsonOrNull(json, 'fee_flat_amount'),
  );
}

class const MandateUnit({
  required final String id,
  required final DateTime validFrom,
  final DateTime? endDate,
}) {
  factory MandateUnit.fromJson(Map<String, Object?> json) => MandateUnit(
    id: Json.string(json, 'id'),
    validFrom: Json.day(json, 'valid_from'),
    endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
  );
}

class const OwnerMandate({
  required final String id,
  required final String reference,
  required final String status,
  required final String agencyName,
  required final DateTime startsOn,
  required final bool tacitRenewal,
  required final List<MandateUnit> units,
  final DateTime? endDate,
  final int? noticeMonths,
  final MandateEndRequest? endRequest,
  final MandateTerms? terms,
}) {
  factory OwnerMandate.fromJson(Map<String, Object?> json) {
    final request = Json.childOrNull(json, 'end_request');
    final terms = Json.childOrNull(json, 'terms');
    return OwnerMandate(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      status: Json.string(json, 'status'),
      agencyName:
          Json.stringOrNull(Json.child(json, 'agency'), 'name') ?? 'Agence',
      startsOn: Json.day(json, 'starts_on'),
      tacitRenewal: Json.boolean(json, 'tacit_renewal'),
      endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
      noticeMonths: Json.integerOrNull(json, 'notice_months'),
      endRequest: request == null ? null : MandateEndRequest.fromJson(request),
      terms: terms == null ? null : MandateTerms.fromJson(terms),
      units: [
        for (final unit in Json.list(json['units'], 'lots du mandat'))
          MandateUnit.fromJson(Json.object(unit, 'lot du mandat')),
      ],
    );
  }

  bool get isActive => status == 'active';

  bool get endRequested => endRequest?.pending ?? false;

  MandateUnit? unit(String unitId) {
    for (final entry in units) {
      if (entry.id == unitId) return entry;
    }
    return null;
  }

  OwnerMandate withEndRequest(MandateEndRequest? request) => OwnerMandate(
    id: id,
    reference: reference,
    status: status,
    agencyName: agencyName,
    startsOn: startsOn,
    tacitRenewal: tacitRenewal,
    units: units,
    endDate: endDate,
    noticeMonths: noticeMonths,
    endRequest: request,
    terms: terms,
  );
}
