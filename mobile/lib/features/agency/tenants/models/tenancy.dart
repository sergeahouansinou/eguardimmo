import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import '../../leases/models/lease_detail.dart' as detail;
import '../../models/portfolio.dart';

enum LeaseRole(final String label, final String key) {
  tenant('Locataire', 'tenant'),
  guarantor('Garant', 'guarantor'),
  occupant('Occupant', 'occupant');

  static LeaseRole parse(String value) => values.firstWhere(
    (role) => role.key == value,
    orElse: () => throw FormatException('Rôle de bail inconnu : $value'),
  );
}

class const TenancyLine({
  required final String leaseId,
  required final String reference,
  required final LeaseRole role,
  required final AgencyLeasePhase phase,
  required final DateTime since,
  final String? unitLabel,
  final DateTime? endDate,
}) {
  factory TenancyLine.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'main_unit');
    return TenancyLine(
      leaseId: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      role: LeaseRole.parse(Json.string(json, 'role')),
      phase: AgencyLeasePhase.parse(Json.string(json, 'phase')),
      since: Json.day(json, 'since'),
      endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
      unitLabel: unit == null
          ? null
          : '${Json.string(Json.child(unit, 'property'), 'name')} · ${Json.string(unit, 'reference')}',
    );
  }

  bool get isLive =>
      phase == AgencyLeasePhase.running ||
      phase == AgencyLeasePhase.notice ||
      phase == AgencyLeasePhase.upcoming;
}

class const LeaseGuarantee({
  required final Money limit,
  final DateTime? endsOn,
}) {}

/// Une partie d'un bail : locataire, colocataire, garant ou occupant.
class const LeaseParty({
  required final String partyId,
  required final String name,
  required final LeaseRole role,
  required final bool jointLiability,
  required final DateTime validFrom,
  final String? guaranteesPartyId,
  final LeaseGuarantee? guarantee,
  final DateTime? endDate,
}) {
  factory LeaseParty.fromJson(Map<String, Object?> json) {
    final guarantee = Json.childOrNull(json, 'guarantee');
    return LeaseParty(
      partyId: Json.string(Json.child(json, 'party'), 'id'),
      name: Json.string(Json.child(json, 'party'), 'display_name'),
      role: LeaseRole.parse(Json.string(json, 'role')),
      jointLiability: Json.boolean(json, 'joint_liability'),
      guaranteesPartyId: Json.stringOrNull(json, 'guarantees_party_id'),
      guarantee: guarantee == null
          ? null
          : LeaseGuarantee(
              limit: Money.fromJson(guarantee, 'limit'),
              endsOn: guarantee['ends_on'] == null
                  ? null
                  : Json.day(guarantee, 'ends_on'),
            ),
      validFrom: Json.day(json, 'valid_from'),
      endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
    );
  }

  bool get isActive => endDate == null;
}

/// Bail d'un locataire avec toutes ses parties (colocataires, garants).
class const TenantLease({
  required final TenancyLine line,
  required final List<LeaseParty> parties,
  final detail.Lease? lease,
  final Money? balance,
  final Money? overdue,
}) {}

class const LeaseBalance({
  required final Money balance,
  required final Money overdue,
  required final Money advance,
  required final int unpaidCount,
}) {
  factory LeaseBalance.fromJson(Map<String, Object?> json) => LeaseBalance(
    balance: Money.fromJson(json, 'balance'),
    overdue: Money.fromJson(json, 'overdue'),
    advance: Money.fromJson(json, 'advance'),
    unpaidCount: Json.integer(json, 'unpaid_count'),
  );
}
