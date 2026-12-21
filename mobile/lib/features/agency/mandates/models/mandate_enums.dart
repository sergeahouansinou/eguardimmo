T parseKeyed<T>(
  List<T> values,
  String Function(T value) keyOf,
  String key,
  String what,
) {
  for (final value in values) {
    if (keyOf(value) == key) return value;
  }
  throw FormatException('$what inconnu : $key');
}

enum MandateStatus(final String key, final String label) {
  draft('draft', 'Brouillon'),
  active('active', 'Actif'),
  suspended('suspended', 'Suspendu'),
  terminated('terminated', 'Terminé'),
  expired('expired', 'Expiré');

  static MandateStatus parse(String key) =>
      parseKeyed(values, (value) => value.key, key, 'Statut de mandat');

  bool get isRunning => this == active || this == suspended;
}

enum FeeKind(final String key, final String label) {
  percentage('percentage', 'Pourcentage'),
  flat('flat', 'Forfait');

  static FeeKind parse(String key) =>
      parseKeyed(values, (value) => value.key, key, 'Type d’honoraires');
}

enum FeeBase(final String key, final String label) {
  rent('rent', 'Loyer'),
  rentAndCharges('rent_and_charges', 'Loyer et charges');

  static FeeBase parse(String key) =>
      parseKeyed(values, (value) => value.key, key, 'Base d’honoraires');
}

enum FeeTaxMode(final String key, final String label) {
  exclTax('excl_tax', 'Hors taxes'),
  inclTax('incl_tax', 'Toutes taxes comprises');

  static FeeTaxMode parse(String key) =>
      parseKeyed(values, (value) => value.key, key, 'Régime de taxe');
}

enum TermReason(final String key, final String label) {
  initial('initial', 'Conditions initiales'),
  amendment('amendment', 'Avenant');

  static TermReason parse(String key) =>
      parseKeyed(values, (value) => value.key, key, 'Motif de conditions');
}

enum EndRequestStatus(final String key, final String label) {
  pending('pending', 'En attente'),
  cancelled('cancelled', 'Annulée par le propriétaire'),
  dismissed('dismissed', 'Écartée'),
  fulfilled('fulfilled', 'Satisfaite');

  static EndRequestStatus parse(String key) =>
      parseKeyed(values, (value) => value.key, key, 'Statut de demande de fin');
}

enum MandateDocumentKind(final String key, final String label) {
  mandate('mandate', 'Mandat'),
  amendment('amendment', 'Avenant'),
  diagnostic('diagnostic', 'Diagnostic'),
  insurance('insurance', 'Assurance'),
  other('other', 'Autre pièce');

  static MandateDocumentKind parse(String key) =>
      parseKeyed(values, (value) => value.key, key, 'Type de pièce');

  bool get shareable => this != amendment;

  static List<MandateDocumentKind> get shareableKinds => [
    for (final kind in values)
      if (kind.shareable) kind,
  ];
}
