import '../../../../../core/models/money.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import 'owner_funds_enums.dart';

class const FeeMandate({
  required final String id,
  required final String reference,
  required final String mandantName,
  required final String currency,
  required final FeeKind? kind,
  required final int? basisPoints,
  required final Money? flatAmount,
  required final FeeBase? base,
  required final Money? minimum,
  required final FeeTaxMode? taxMode,
}) {
  factory FeeMandate.fromJson(Map<String, Object?> json) {
    final terms = Json.childOrNull(json, 'terms');
    final mandant = Json.child(json, 'mandant');
    final kind = terms == null ? null : Json.stringOrNull(terms, 'fee_kind');
    return FeeMandate(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      mandantName: Json.boolean(mandant, 'is_anonymized')
          ? 'Mandant anonymisé'
          : Json.string(mandant, 'display_name'),
      currency: Json.string(json, 'currency'),
      kind: kind == null ? null : FeeKind.parse(kind),
      basisPoints: terms == null
          ? null
          : Json.integerOrNull(terms, 'fee_basis_points'),
      flatAmount: terms == null
          ? null
          : Money.fromJsonOrNull(terms, 'fee_flat_amount'),
      base: terms == null
          ? null
          : FeeBase.parseOrNull(Json.stringOrNull(terms, 'fee_base')),
      minimum: terms == null
          ? null
          : Money.fromJsonOrNull(terms, 'fee_minimum_amount'),
      taxMode: terms == null
          ? null
          : FeeTaxMode.parse(Json.string(terms, 'fee_tax_mode')),
    );
  }

  static CursorPage<FeeMandate> page(Object? body) =>
      CursorPages.parse(body, 'mandats', FeeMandate.fromJson);
}

class const FeeAmounts({
  required final String source,
  required final Money net,
  required final Money tax,
  required final Money total,
  required final bool minimumApplied,
}) {
  factory FeeAmounts.fromJson(Map<String, Object?> json) => FeeAmounts(
    source: Json.string(json, 'source'),
    net: Money.fromJson(json, 'fee_net'),
    tax: Money.fromJson(json, 'tax_amount'),
    total: Money.fromJson(json, 'fee_total'),
    minimumApplied: Json.boolean(json, 'minimum_applied'),
  );
}

class const FeeSimulationMonth({
  required final String month,
  required final Money baseRent,
  required final Money baseCharges,
  required final FeeAmounts? current,
  required final FeeAmounts simulated,
  required final Money? differenceTotal,
}) {
  factory FeeSimulationMonth.fromJson(Map<String, Object?> json) {
    final current = Json.childOrNull(json, 'current');
    final difference = Json.childOrNull(json, 'difference');
    return FeeSimulationMonth(
      month: Json.string(json, 'month'),
      baseRent: Money.fromJson(json, 'base_rent'),
      baseCharges: Money.fromJson(json, 'base_charges'),
      current: current == null ? null : FeeAmounts.fromJson(current),
      simulated: FeeAmounts.fromJson(Json.child(json, 'simulated')),
      differenceTotal: difference == null
          ? null
          : Money.fromJson(difference, 'fee_total'),
    );
  }
}

class const FeeTotals({
  required final Money simulatedTotal,
  required final Money? currentTotal,
  required final Money? differenceTotal,
}) {}

class const FeeSimulation({
  required final List<FeeSimulationMonth> months,
  required final bool noClosedPeriod,
  required final FeeTotals? totals,
}) {
  factory FeeSimulation.fromJson(Object? body) {
    final root = Json.object(body, 'simulation');
    final meta = Json.child(root, 'meta');
    final totals = Json.childOrNull(meta, 'totals');
    return FeeSimulation(
      months: [
        for (final entry in Json.dataList(root, 'simulation'))
          FeeSimulationMonth.fromJson(Json.object(entry, 'mois')),
      ],
      noClosedPeriod: Json.stringOrNull(meta, 'reason') == 'no_closed_period',
      totals: totals == null
          ? null
          : FeeTotals(
              simulatedTotal: Money.fromJson(totals, 'simulated_fee_total'),
              currentTotal: Money.fromJsonOrNull(totals, 'current_fee_total'),
              differenceTotal: Money.fromJsonOrNull(
                totals,
                'difference_fee_total',
              ),
            ),
    );
  }
}
