import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

class const UnitOption({
  required final String id,
  required final String reference,
  required final String propertyName,
  final String? typeLabel,
}) {
  factory UnitOption.fromJson(Map<String, Object?> json) {
    final type = Json.childOrNull(json, 'unit_type');
    return UnitOption(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      propertyName: Json.string(Json.child(json, 'property'), 'name'),
      typeLabel: type == null ? null : Json.stringOrNull(type, 'label'),
    );
  }

  String get title => '$propertyName · $reference';
}

class const NatureTerm({
  required final String id,
  required final String key,
  required final String label,
  required final bool insuranceRequired,
}) {
  factory NatureTerm.fromJson(Map<String, Object?> json) {
    final labels = Json.child(json, 'labels');
    final metadata = Json.childOrNull(json, 'metadata');
    return NatureTerm(
      id: Json.string(json, 'id'),
      key: Json.string(json, 'key'),
      label:
          Json.stringOrNull(labels, 'fr') ??
          Json.stringOrNull(labels, 'en') ??
          Json.string(json, 'key'),
      insuranceRequired:
          metadata != null && metadata['insurance_required'] == true,
    );
  }
}

class const InterventionTenant({
  required final String id,
  required final String name,
  required final String leaseId,
}) {
  factory InterventionTenant.fromJson(Map<String, Object?> json) =>
      InterventionTenant(
        id: Json.string(json, 'id'),
        name: Json.string(json, 'name'),
        leaseId: Json.string(json, 'lease_id'),
      );
}

class const InterventionContext({
  required final UnitOption unit,
  required final List<InterventionTenant> tenants,
  final String? mandantName,
  final String? mandateId,
  final String? mandateReference,
  final bool mandateSuspended = false,
  final Money? worksLimit,
  final String? leaseId,
  final String? leaseReference,
}) {
  factory InterventionContext.fromJson(Map<String, Object?> json) {
    final mandate = Json.childOrNull(json, 'mandate');
    final mandant = Json.childOrNull(json, 'mandant');
    final lease = Json.childOrNull(json, 'lease');
    final unit = Json.child(json, 'unit');
    return InterventionContext(
      unit: UnitOption(
        id: Json.string(unit, 'id'),
        reference: Json.string(unit, 'reference'),
        propertyName: Json.string(unit, 'property_name'),
      ),
      tenants: [
        for (final tenant in Json.list(json['tenants'], 'tenants'))
          InterventionTenant.fromJson(Json.object(tenant, 'locataire')),
      ],
      mandantName: mandant == null ? null : Json.stringOrNull(mandant, 'name'),
      mandateId: mandate == null ? null : Json.string(mandate, 'id'),
      mandateReference: mandate == null
          ? null
          : Json.stringOrNull(mandate, 'reference'),
      mandateSuspended: mandate != null && mandate['is_suspended'] == true,
      worksLimit: Money.fromJsonOrNull(json, 'works_limit'),
      leaseId: lease == null ? null : Json.string(lease, 'id'),
      leaseReference: lease == null
          ? null
          : Json.stringOrNull(lease, 'reference'),
    );
  }
}
