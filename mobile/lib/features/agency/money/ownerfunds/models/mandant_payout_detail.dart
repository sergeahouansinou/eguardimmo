import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'payouts_overview.dart';

class const PayoutUnit({
  required final String reference,
  required final String? propertyName,
  required final List<String> tenants,
  required final Money collected,
  required final Money? fees,
  required final Money? net,
}) {
  factory PayoutUnit.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'unit');
    return PayoutUnit(
      reference: unit == null ? 'Lot' : Json.string(unit, 'reference'),
      propertyName: unit == null
          ? null
          : Json.stringOrNull(unit, 'property_name'),
      tenants: [
        for (final tenant in Json.list(json['tenants'], 'tenants'))
          Json.string(Json.object(tenant, 'locataire'), 'display_name'),
      ],
      collected: Money.fromJson(json, 'collected'),
      fees: Money.fromJsonOrNull(json, 'fees'),
      net: Money.fromJsonOrNull(json, 'net'),
    );
  }
}

class const PayoutCalculation({
  required final Money collected,
  required final Money? feesNet,
  required final Money? feesTax,
  required final Money works,
  required final Money? net,
}) {
  factory PayoutCalculation.fromJson(Map<String, Object?> json) =>
      PayoutCalculation(
        collected: Money.fromJson(json, 'collected'),
        feesNet: Money.fromJsonOrNull(json, 'fees_net'),
        feesTax: Money.fromJsonOrNull(json, 'fees_tax'),
        works: Money.fromJson(json, 'works'),
        net: Money.fromJsonOrNull(json, 'net'),
      );
}

class const ManagementReportRef(
  final String id,
  final String status,
  final String? number,
) {
  factory ManagementReportRef.fromJson(Map<String, Object?> json) =>
      ManagementReportRef(
        Json.string(json, 'id'),
        Json.string(json, 'status'),
        Json.stringOrNull(json, 'number'),
      );

  bool get hasPdf => status == 'generated' || status == 'published';
}

/// Calcul du mois d'un mandant (`/reporting/funds/payouts/mandants/{id}`).
class const MandantPayoutDetail({
  required final String month,
  required final bool available,
  required final MandantRef mandant,
  required final DateTime? scheduledOn,
  required final List<PayoutUnit> units,
  required final PayoutCalculation calculation,
  required final String beneficiary,
  required final String? bankLast4,
  required final ManagementReportRef? report,
}) {
  factory MandantPayoutDetail.fromJson(Map<String, Object?> json) {
    final beneficiary = Json.child(json, 'beneficiary');
    final report = Json.childOrNull(json, 'report');
    return MandantPayoutDetail(
      month: Json.string(json, 'month'),
      available: Json.boolean(json, 'available'),
      mandant: MandantRef.fromJson(Json.child(json, 'mandant')),
      scheduledOn: json['scheduled_on'] == null
          ? null
          : Json.day(json, 'scheduled_on'),
      units: [
        for (final entry in Json.list(json['units'], 'units'))
          PayoutUnit.fromJson(Json.object(entry, 'lot')),
      ],
      calculation: PayoutCalculation.fromJson(Json.child(json, 'calculation')),
      beneficiary: Json.string(beneficiary, 'name'),
      bankLast4: Json.stringOrNull(beneficiary, 'bank_last4'),
      report: report == null ? null : ManagementReportRef.fromJson(report),
    );
  }
}
