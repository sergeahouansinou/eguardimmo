import '../../../../core/models/address.dart';
import '../../../../core/models/money.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';

enum AttestationType(final String label, final String key, final String hint) {
  rent(
    'Attestation de loyer',
    'rent',
    'Certifie les loyers et charges payés sur une période.',
  ),
  residence(
    'Attestation de domicile',
    'residence',
    'Certifie que le locataire réside au bien sous bail actif.',
  );

  static AttestationType parse(String value) {
    for (final type in values) {
      if (type.key == value) return type;
    }
    throw FormatException('Type d’attestation inconnu : $value');
  }
}

class const AttestationTotals({
  required final Money rent,
  required final Money charges,
  required final Money total,
}) {
  factory AttestationTotals.fromJson(Map<String, Object?> json) =>
      AttestationTotals(
        rent: Money.fromJson(json, 'rent'),
        charges: Money.fromJson(json, 'charges'),
        total: Money.fromJson(json, 'total'),
      );
}

class const AttestationTenant({
  required final String partyId,
  required final String name,
}) {
  factory AttestationTenant.fromJson(Map<String, Object?> json) =>
      AttestationTenant(
        partyId: Json.string(json, 'party_id'),
        name: Json.string(json, 'name'),
      );
}

class const AttestationUnit({
  required final String id,
  required final String reference,
  required final String propertyName,
  required final Address address,
}) {
  factory AttestationUnit.fromJson(Map<String, Object?> json) =>
      AttestationUnit(
        id: Json.string(json, 'id'),
        reference: Json.string(json, 'reference'),
        propertyName: Json.string(json, 'property_name'),
        address: Address.fromJson(Json.child(json, 'address')),
      );
}

class const Attestation({
  required final String id,
  required final String number,
  required final AttestationType type,
  required final String leaseId,
  required final String leaseReference,
  required final String currency,
  required final List<AttestationTenant> tenants,
  required final DateTime issuedAt,
  final DateTime? periodStart,
  final DateTime? periodEnd,
  final DateTime? asOf,
  final AttestationTotals? totals,
  final AttestationUnit? unit,
}) {
  factory Attestation.fromJson(Map<String, Object?> json) {
    final period = Json.childOrNull(json, 'period');
    final totals = Json.childOrNull(json, 'totals');
    final unit = Json.childOrNull(json, 'unit');
    return Attestation(
      id: Json.string(json, 'id'),
      number: Json.string(json, 'number'),
      type: AttestationType.parse(Json.string(json, 'type')),
      leaseId: Json.string(json, 'lease_id'),
      leaseReference: Json.string(json, 'lease_reference'),
      currency: Json.string(json, 'currency'),
      tenants: [
        for (final entry in Json.list(json['tenants'], 'tenants'))
          AttestationTenant.fromJson(Json.object(entry, 'locataire')),
      ],
      issuedAt: Json.date(json, 'issued_at'),
      periodStart: period == null ? null : Json.day(period, 'start'),
      periodEnd: period == null ? null : Json.day(period, 'end'),
      asOf: json['as_of'] == null ? null : Json.day(json, 'as_of'),
      totals: totals == null ? null : AttestationTotals.fromJson(totals),
      unit: unit == null ? null : AttestationUnit.fromJson(unit),
    );
  }

  String get scope => switch (type) {
    AttestationType.rent when periodStart != null && periodEnd != null =>
      Formatters.dateRange(periodStart!, periodEnd!),
    AttestationType.residence when asOf != null =>
      'Au ${Formatters.dateLong(asOf!)}',
    _ => '',
  };
}

class const AttestationCommand({
  required final String leaseId,
  required final AttestationType type,
  final DateTime? periodStart,
  final DateTime? periodEnd,
  final DateTime? asOf,
}) {
  Map<String, Object?> toJson() => switch (type) {
    AttestationType.rent => {
      'type': type.key,
      'period_start': Formatters.isoDate(periodStart!),
      'period_end': Formatters.isoDate(periodEnd!),
    },
    AttestationType.residence => {
      'type': type.key,
      if (asOf case final day?) 'as_of': Formatters.isoDate(day),
    },
  };

  String get fingerprint => '$leaseId|${toJson()}';
}
