import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';

class const RentAmounts({
  required final Money called,
  required final Money collected,
  required final Money fees,
  required final Money works,
  required final Money net,
}) {
  factory RentAmounts.fromJson(Map<String, Object?> json) => RentAmounts(
    called: Money.fromJson(json, 'called'),
    collected: Money.fromJson(json, 'collected'),
    fees: Money.fromJson(json, 'fees'),
    works: Money.fromJson(json, 'works'),
    net: Money.fromJson(json, 'net'),
  );
}

class const UnitRent({
  required final String unitId,
  required final RentAmounts amounts,
  final Money? arrears,
}) {
  factory UnitRent.fromJson(Map<String, Object?> json) => UnitRent(
    unitId: Json.string(Json.child(json, 'unit'), 'id'),
    amounts: RentAmounts.fromJson(Json.child(json, 'amounts')),
    arrears: Money.fromJsonOrNull(json, 'arrears'),
  );
}

/// Un couple (agence, mandant) d'un mois de loyers : montants par lot et totaux.
class const RentBlock({
  required final String agencyId,
  required final String mandantName,
  required final String currency,
  required final List<UnitRent> units,
  required final RentAmounts totals,
}) {
  factory RentBlock.fromJson(Map<String, Object?> json) => RentBlock(
    agencyId: Json.string(Json.child(json, 'agency'), 'id'),
    mandantName: Json.stringOrNull(Json.child(json, 'mandant'), 'name') ?? '',
    currency: Json.string(json, 'currency'),
    units: [
      for (final unit in Json.list(json['units'], 'lots du mois'))
        UnitRent.fromJson(Json.object(unit, 'lot du mois')),
    ],
    totals: RentAmounts.fromJson(Json.child(json, 'totals')),
  );

  UnitRent? unit(String unitId) {
    for (final entry in units) {
      if (entry.unitId == unitId) return entry;
    }
    return null;
  }
}

/// Loyers d'un mois : `null` pour [block] quand le compte n'a aucun couple
/// visible ce mois-là (jamais un zéro inventé).
class const RentMonth({required final DateTime month, final RentBlock? block}) {
  static RentMonth fromJson(
    Map<String, Object?> json, {
    required DateTime month,
    required String agencyId,
    required String mandantName,
  }) {
    final blocks = [
      for (final entry in Json.list(json['mandants'], 'mandants'))
        RentBlock.fromJson(Json.object(entry, 'mandant')),
    ];
    final ofAgency = [
      for (final block in blocks)
        if (block.agencyId == agencyId) block,
    ];
    final named = [
      for (final block in ofAgency)
        if (block.mandantName == mandantName) block,
    ];
    return RentMonth(
      month: month,
      block: named.isNotEmpty
          ? named.first
          : (ofAgency.length == 1 ? ofAgency.first : null),
    );
  }
}
