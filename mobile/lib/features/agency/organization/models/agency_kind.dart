enum AgencyKind(
  final String wire,
  final String label,
  final String nameLabel,
  final String hint,
) {
  agency(
    'agency',
    'Agence',
    'Raison sociale',
    'Une agence peut inviter des collaborateurs et gérer des mandats.',
  ),
  individual(
    'individual',
    'Bailleur individuel',
    'Nom du compte',
    'Un bailleur individuel n’a qu’un seul membre, sans équipe.',
  );

  static AgencyKind? fromWire(String wire) {
    for (final kind in values) {
      if (kind.wire == wire) return kind;
    }
    return null;
  }
}
