import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

enum AttestationKind(final String key, final String label) {
  residence('residence', 'Résidence'),
  rent('rent', 'Loyer à jour');

  static AttestationKind? tryParse(String key) {
    for (final kind in values) {
      if (kind.key == key) return kind;
    }
    return null;
  }
}

class const LeaseAttestation({
  required final String id,
  required final String number,
  required final AttestationKind kind,
  required final String leaseId,
  required final DateTime issuedAt,
  final DateTime? periodStart,
  final DateTime? periodEnd,
  final DateTime? asOf,
  final Money? total,
}) {
  static LeaseAttestation? tryParse(Map<String, Object?> json) {
    final kind = AttestationKind.tryParse(Json.string(json, 'type'));
    if (kind == null) return null;
    final period = Json.childOrNull(json, 'period');
    final totals = Json.childOrNull(json, 'totals');
    return LeaseAttestation(
      id: Json.string(json, 'id'),
      number: Json.string(json, 'number'),
      kind: kind,
      leaseId: Json.string(json, 'lease_id'),
      issuedAt: Json.date(json, 'issued_at'),
      periodStart: period == null ? null : Json.day(period, 'start'),
      periodEnd: period == null || period['end'] == null
          ? null
          : Json.day(period, 'end'),
      asOf: json['as_of'] == null ? null : Json.day(json, 'as_of'),
      total: totals == null ? null : Money.fromJson(totals, 'total'),
    );
  }

  String get fileName => '$number.pdf';
}
