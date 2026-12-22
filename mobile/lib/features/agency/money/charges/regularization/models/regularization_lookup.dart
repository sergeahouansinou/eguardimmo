import '../../../../../../core/utils/json_reader.dart';

class const TenantChoice({
  required final String id,
  required final String name,
  final String? email,
}) {
  factory TenantChoice.fromJson(Map<String, Object?> json) => TenantChoice(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'display_name'),
    email: Json.stringOrNull(json, 'primary_email'),
  );
}

class const LeaseChoice({
  required final String id,
  required final String reference,
  required final String? propertyId,
  required final String? label,
  required final DateTime since,
  required final DateTime? endsOn,
}) {
  factory LeaseChoice.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'main_unit');
    final property = unit == null ? null : Json.child(unit, 'property');
    return LeaseChoice(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      propertyId: property == null ? null : Json.string(property, 'id'),
      label: unit == null
          ? null
          : '${Json.string(property!, 'name')} · ${Json.string(unit, 'reference')}',
      since: Json.day(json, 'since'),
      endsOn: json['end_date'] == null ? null : Json.day(json, 'end_date'),
    );
  }
}

/// Bail d'un locataire : seuls les baux dont la personne est locataire sont
/// proposés.
List<LeaseChoice> tenantLeases(Object? body) {
  final leases = <LeaseChoice>[];
  for (final entry in Json.dataList(body, 'baux du locataire')) {
    final item = Json.object(entry, 'locataire');
    for (final line in Json.list(item['leases'], 'baux')) {
      final lease = Json.object(line, 'bail');
      if (Json.string(lease, 'role') == 'tenant') {
        leases.add(LeaseChoice.fromJson(lease));
      }
    }
  }
  return leases;
}
