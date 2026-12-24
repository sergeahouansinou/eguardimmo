import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import '../../money/rent/models/lease_balance.dart';

class const LeaseMandateLink({
  required final String id,
  required final String reference,
}) {
  factory LeaseMandateLink.fromJson(Map<String, Object?> json) =>
      LeaseMandateLink(
        id: Json.string(json, 'id'),
        reference: Json.string(json, 'reference'),
      );
}

class const LeaseRentSummary({
  required final Money rent,
  required final Money charges,
  required final Money total,
  final Money? deposit,
}) {
  factory LeaseRentSummary.fromJson(Map<String, Object?> json) =>
      LeaseRentSummary(
        rent: Money.fromJson(json, 'rent'),
        charges: Money.fromJson(json, 'charges'),
        total: Money.fromJson(json, 'total'),
        deposit: Money.fromJsonOrNull(json, 'deposit'),
      );
}

/// Fiche location d'un bail (`GET …/reporting/leases/{id}`) : ce que le bail
/// seul ne porte pas (mandat, adresse, surface, total mensuel, dépôt encaissé).
class const LeaseTenancy({
  final LeaseMandateLink? mandate,
  final String? mandantName,
  final LeaseRentSummary? rent,
  final Money? depositHeld,
  final DateTime? nextRevisionOn,
  final String? address,
  final int? surfaceHundredths,
}) {
  factory LeaseTenancy.fromJson(Map<String, Object?> json) {
    final mandate = Json.childOrNull(json, 'mandate');
    final mandant = Json.childOrNull(json, 'mandant');
    final rent = Json.childOrNull(json, 'rent');
    final unit = Json.childOrNull(json, 'unit');
    return LeaseTenancy(
      mandate: mandate == null ? null : LeaseMandateLink.fromJson(mandate),
      mandantName: mandant == null
          ? null
          : Json.stringOrNull(mandant, 'display_name'),
      rent: rent == null ? null : LeaseRentSummary.fromJson(rent),
      depositHeld: Money.fromJsonOrNull(json, 'deposit_held'),
      nextRevisionOn: json['next_revision_on'] == null
          ? null
          : Json.day(json, 'next_revision_on'),
      address: unit == null ? null : Json.stringOrNull(unit, 'address'),
      surfaceHundredths: unit == null
          ? null
          : Json.integerOrNull(unit, 'surface_hundredths'),
    );
  }
}

/// Une lecture complémentaire a réussi ou n'a pas pu être vérifiée : jamais
/// d'état « vide » déguisé en panne.
class const LeaseExtras({
  final LeaseTenancy? tenancy,
  final LeaseBalance? balance,
  final bool tenancyUnavailable = false,
  final bool balanceUnavailable = false,
}) {}
