import '../../../../core/widgets/status_pill.dart';

enum CertificateState(
  final String key,
  final String label,
  final PillTone tone,
) {
  valid('valid', 'Valide', PillTone.success),
  toRenew('to_renew', 'À renouveler', PillTone.warning),
  expired('expired', 'Échue', PillTone.danger);

  static CertificateState parse(String value) => switch (value) {
    'valid' => valid,
    'to_renew' => toRenew,
    'expired' => expired,
    _ => throw FormatException('État de pièce inconnu : $value'),
  };

  int get urgency => switch (this) {
    expired => 0,
    toRenew => 1,
    valid => 2,
  };
}

/// Couverture d'une obligation : une pièce échue ne couvre plus rien.
enum CoverageState(final String label, final PillTone tone) {
  valid('Couverte', PillTone.success),
  expiring('À renouveler', PillTone.warning),
  missing('Manquante', PillTone.danger),
}
