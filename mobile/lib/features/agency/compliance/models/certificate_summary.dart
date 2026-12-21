import '../../../../core/utils/json_reader.dart';
import 'certificate.dart';

class const NextExpiry({
  required final int days,
  required final Certificate certificate,
}) {
  factory NextExpiry.fromJson(Map<String, Object?> json) => NextExpiry(
    days: Json.integer(json, 'days'),
    certificate: Certificate.fromJson(Json.child(json, 'certificate')),
  );
}

/// Synthèse servie par `GET /certificates/summary` (pièces non remplacées).
class const CertificateSummary({
  required final int total,
  required final int withFile,
  required final int valid,
  required final int toRenew,
  required final int expired,
  required final bool professionalCardValid,
  required final List<Certificate> alerts,
  final NextExpiry? nextExpiry,
}) {
  factory CertificateSummary.fromJson(Map<String, Object?> json) =>
      CertificateSummary(
        total: Json.integer(json, 'total'),
        withFile: Json.integer(json, 'with_file'),
        valid: Json.integer(json, 'valid'),
        toRenew: Json.integer(json, 'to_renew'),
        expired: Json.integer(json, 'expired'),
        professionalCardValid: Json.boolean(json, 'professional_card_valid'),
        nextExpiry: switch (Json.childOrNull(json, 'next_expiry')) {
          final next? => NextExpiry.fromJson(next),
          null => null,
        },
        alerts: [
          for (final entry in Json.list(json['alerts'], 'alerts'))
            Certificate.fromJson(Json.object(entry, 'alerte')),
        ],
      );

  int get withoutFile => total - withFile;
}
