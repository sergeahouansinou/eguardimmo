import '../../../../core/utils/json_reader.dart';

enum OccupancyPhase(final String key, final String label) {
  draft('draft', 'Brouillon'),
  upcoming('upcoming', 'À venir'),
  running('running', 'En cours'),
  notice('notice', 'Congé donné'),
  ended('ended', 'Terminé');

  static OccupancyPhase? parse(String? key) {
    for (final phase in values) {
      if (phase.key == key) return phase;
    }
    return null;
  }
}

class const OccupancyTenant({
  required final String id,
  required final String displayName,
  required final String kind,
  required final bool isAnonymized,
}) {
  factory OccupancyTenant.fromJson(Map<String, Object?> json) =>
      OccupancyTenant(
        id: Json.string(json, 'id'),
        displayName: Json.string(json, 'display_name'),
        kind: Json.string(json, 'kind'),
        isAnonymized: Json.boolean(json, 'is_anonymized'),
      );
}

class const OccupancyLease({
  required final String id,
  required final String reference,
  final OccupancyPhase? phase,
  required final DateTime startsOn,
  final DateTime? endDate,
  required final List<OccupancyTenant> tenants,
}) {
  factory OccupancyLease.fromJson(Map<String, Object?> json) => OccupancyLease(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    phase: OccupancyPhase.parse(Json.stringOrNull(json, 'phase')),
    startsOn: Json.day(json, 'starts_on'),
    endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
    tenants: [
      for (final entry in Json.list(json['tenants'], 'tenants'))
        OccupancyTenant.fromJson(Json.object(entry, 'locataire')),
    ],
  );

  String get tenantNames => tenants.map((t) => t.displayName).join(', ');
}

class const Occupancy({
  required final String unitId,
  required final bool vacant,
  final DateTime? since,
  final OccupancyLease? lease,
}) {
  factory Occupancy.fromJson(Map<String, Object?> json) {
    final lease = Json.childOrNull(json, 'lease');
    return Occupancy(
      unitId: Json.string(Json.child(json, 'unit'), 'id'),
      vacant: Json.boolean(json, 'vacant'),
      since: json['since'] == null ? null : Json.day(json, 'since'),
      lease: lease == null ? null : OccupancyLease.fromJson(lease),
    );
  }

  String get label => vacant ? 'Libre' : 'Loué';
}
