import '../../../../core/models/address.dart';
import '../../../../core/utils/json_reader.dart';
import '../../models/portfolio.dart';

/// Bail proposé à la création : locataires, lot et bien. L'adresse vient de la
/// liste des biens, absente de la liste des baux.
class const InspectionLease({
  required final String id,
  required final String reference,
  required final AgencyLeasePhase phase,
  required final DateTime startsOn,
  required final List<String> tenantNames,
  required final String? propertyId,
  required final String? propertyName,
  required final String? unitReference,
  final Address? address,
}) {
  factory InspectionLease.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'main_unit');
    final property = unit == null ? null : Json.child(unit, 'property');
    return InspectionLease(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      phase: AgencyLeasePhase.parse(Json.string(json, 'phase')),
      startsOn: Json.day(json, 'starts_on'),
      tenantNames: [
        for (final tenant in Json.list(json['tenants'], 'tenants'))
          Json.string(Json.object(tenant, 'locataire'), 'display_name'),
      ],
      propertyId: property == null ? null : Json.string(property, 'id'),
      propertyName: property == null ? null : Json.string(property, 'name'),
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
    );
  }

  InspectionLease withAddress(Address? value) => InspectionLease(
    id: id,
    reference: reference,
    phase: phase,
    startsOn: startsOn,
    tenantNames: tenantNames,
    propertyId: propertyId,
    propertyName: propertyName,
    unitReference: unitReference,
    address: value,
  );

  String get title => propertyName ?? unitReference ?? 'Lot non précisé';

  String get tenantsLabel =>
      tenantNames.isEmpty ? 'Aucun locataire' : tenantNames.join(', ');

  bool get isDraft => phase == AgencyLeasePhase.draft;
}
