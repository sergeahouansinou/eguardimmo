enum ServiceType(final String key, final String label) {
  morning('morning', 'Matin'),
  afternoon('afternoon', 'Après-midi'),
  evening('evening', 'Soir'),
  night('night', 'Nuit'),
  fullDay('full_day', 'Journée'),
  custom('custom', 'Personnalisé');

  static ServiceType parse(String value) {
    for (final type in values) {
      if (type.key == value) return type;
    }
    throw FormatException('Type de service inconnu : $value');
  }
}

enum ServiceStatus(final String key, final String label) {
  draft('draft', 'Brouillon'),
  published('published', 'Publié'),
  archived('archived', 'Archivé');

  static ServiceStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut de service inconnu : $value');
  }
}

enum UnavailabilityType(final String key, final String label) {
  leave('leave', 'Congé'),
  sick('sick', 'Maladie'),
  personal('personal', 'Personnel'),
  training('training', 'Formation'),
  other('other', 'Autre');

  static UnavailabilityType parse(String value) {
    for (final type in values) {
      if (type.key == value) return type;
    }
    throw FormatException('Type d’indisponibilité inconnu : $value');
  }
}

enum ServiceFilter(final String label, final ServiceStatus? status) {
  all('Tous', null),
  draft('Brouillon', ServiceStatus.draft),
  published('Publié', ServiceStatus.published),
  archived('Archivé', ServiceStatus.archived),
}

enum UnavailabilityFilter(final String label, final bool? isApproved) {
  all('Toutes', null),
  pending('En attente', false),
  approved('Approuvées', true),
}

enum WeekLayer(final String label) {
  all('Tout'),
  assignments('Affectations'),
  unavailabilities('Indispos'),
  events('Événements'),
  tasks('Tâches'),
}
