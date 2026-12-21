enum SubjectKind(final String key, final String label) {
  organization('organization', 'Agence'),
  unit('unit', 'Lot'),
  party('party', 'Tiers'),
  equipment('equipment', 'Équipement'),
  lease('lease', 'Bail'),
  mandate('mandate', 'Mandat');

  static SubjectKind parse(String value) {
    for (final kind in values) {
      if (kind.key == value) return kind;
    }
    throw FormatException('Objet de pièce inconnu : $value');
  }

  /// L'API ne liste pas les équipements : on les affiche, on ne les choisit pas.
  bool get selectable => this != equipment;
}

class const CertificateSubject(final SubjectKind kind, final String id) {
  @override
  bool operator ==(Object other) =>
      other is CertificateSubject && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}
