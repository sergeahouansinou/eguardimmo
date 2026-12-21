import '../../../../core/utils/json_reader.dart';
import 'lease_enums.dart';
import 'lease_refs.dart';

class const LeaseSummary({
  required final String id,
  required final String reference,
  required final String jurisdiction,
  required final String regimeKey,
  required final LeaseStatus status,
  required final LeasePhase phase,
  required final DateTime startsOn,
  required final int durationMonths,
  required final bool tacitRenewal,
  required final Periodicity periodicity,
  required final String currency,
  required final List<PartyRef> tenants,
  required final int lockVersion,
  final DateTime? endDate,
  final UnitRef? mainUnit,
  final DateTime? archivedAt,
}) {
  static const expiryWindowDays = 90;

  factory LeaseSummary.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'main_unit');
    return LeaseSummary(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      jurisdiction: Json.string(json, 'jurisdiction'),
      regimeKey: Json.string(json, 'regime_key'),
      status: LeaseStatus.parse(Json.string(json, 'status')),
      phase: LeasePhase.parse(Json.string(json, 'phase')),
      startsOn: Json.day(json, 'starts_on'),
      endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
      durationMonths: Json.integer(json, 'duration_months'),
      tacitRenewal: Json.boolean(json, 'tacit_renewal'),
      periodicity: Periodicity.parse(Json.string(json, 'periodicity')),
      currency: Json.string(json, 'currency'),
      mainUnit: unit == null ? null : UnitRef.fromJson(unit),
      tenants: [
        for (final tenant in Json.list(json['tenants'], 'tenants'))
          PartyRef.fromJson(Json.object(tenant, 'locataire')),
      ],
      lockVersion: Json.integer(json, 'lock_version'),
      archivedAt: Json.dateOrNull(json, 'archived_at'),
    );
  }

  bool get isArchived => archivedAt != null;

  String get tenantNames => tenants.isEmpty
      ? 'Aucun locataire renseigné'
      : tenants.map((tenant) => tenant.label).join(', ');

  bool endsSoon(DateTime today) {
    final end = endDate;
    if (end == null || phase != LeasePhase.running) return false;
    final day = DateTime(today.year, today.month, today.day);
    final left = end.difference(day).inDays;
    return left >= 0 && left <= expiryWindowDays;
  }
}
