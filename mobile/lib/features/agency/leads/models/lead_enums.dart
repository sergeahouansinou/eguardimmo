enum LeadStatus(final String key, final String label) {
  fresh('new', 'Nouveau'),
  answered('answered', 'Répondu');

  static LeadStatus parse(String key) {
    for (final value in values) {
      if (value.key == key) return value;
    }
    throw FormatException('Statut de lead inconnu : $key');
  }
}

enum LeadSource(final String key, final String label, final bool creatable) {
  app('app', 'Application', false),
  website('website', 'Site web', true),
  phone('phone', 'Téléphone', true),
  walkIn('walk_in', 'Visite directe', true),
  referral('referral', 'Recommandation', true),
  other('other', 'Autre', true);

  static LeadSource parse(String key) {
    for (final value in values) {
      if (value.key == key) return value;
    }
    throw FormatException('Source de lead inconnue : $key');
  }

  static List<LeadSource> get choices => [
    for (final value in values)
      if (value.creatable) value,
  ];
}

enum LeadListingState(final String key, final String label) {
  draft('draft', 'Annonce en brouillon'),
  published('published', 'Annonce en ligne'),
  archived('archived', 'Annonce archivée');

  static LeadListingState parse(String key) {
    for (final value in values) {
      if (value.key == key) return value;
    }
    throw FormatException('Statut d’annonce inconnu : $key');
  }
}

enum LeadFilter(final String label, final LeadStatus? status) {
  all('Tous', null),
  fresh('Nouveaux', LeadStatus.fresh),
  answered('Répondus', LeadStatus.answered),
}
