import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import '../../models/portfolio.dart';
import 'tenancy.dart';
import 'tenant_party.dart';

enum TenantState(final String label) {
  running('Bail en cours'),
  notice('Préavis donné'),
  upcoming('Bail à venir'),
  ended('Bail terminé'),
  noLease('Sans bail');

  static TenantState of(List<TenancyLine> lines) {
    final own = [
      for (final line in lines)
        if (line.role == LeaseRole.tenant) line,
    ];
    if (own.any((line) => line.phase == AgencyLeasePhase.notice)) return notice;
    if (own.any((line) => line.phase == AgencyLeasePhase.running)) {
      return running;
    }
    if (own.any((line) => line.phase == AgencyLeasePhase.upcoming)) {
      return upcoming;
    }
    return own.isEmpty ? noLease : ended;
  }
}

class const PartySummary({
  required final String id,
  required final PartyKind kind,
  required final String name,
  required final bool isAnonymized,
  final String? email,
  final String? phone,
  final DateTime? archivedAt,
}) {
  factory PartySummary.fromJson(Map<String, Object?> json) => PartySummary(
    id: Json.string(json, 'id'),
    kind: PartyKind.parse(Json.string(json, 'kind')),
    name: Json.string(json, 'display_name'),
    email: Json.stringOrNull(json, 'primary_email'),
    phone: Json.stringOrNull(json, 'primary_phone'),
    isAnonymized: Json.boolean(json, 'is_anonymized'),
    archivedAt: Json.dateOrNull(json, 'archived_at'),
  );
}

/// Ligne de la liste des locataires : identité, état du bail et dette.
class const TenantSummary({
  required final PartySummary party,
  required final TenantState state,
  required final int leasesCount,
  final String? unitLabel,
  final String? leaseId,
  final Money? debt,
  final int? daysOverdue,
}) {
  String get id => party.id;

  String get name => party.name;

  bool get isArchived => party.archivedAt != null;

  bool get inDebt => debt != null && !debt!.isZero;

  bool get hasLiveLease =>
      state == TenantState.running ||
      state == TenantState.notice ||
      state == TenantState.upcoming;

  TenantStanding get standing => inDebt
      ? TenantStanding.overdue
      : hasLiveLease
      ? TenantStanding.upToDate
      : TenantStanding.noLease;

  String get subtitle => unitLabel ?? party.email ?? party.phone ?? '';
}

enum TenantStanding(final String label) {
  overdue('En retard'),
  upToDate('À jour'),
  noLease('Sans bail'),
}
