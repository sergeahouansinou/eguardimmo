enum EventKind(final String key, final String label) {
  appointment('appointment', 'Rendez-vous'),
  visit('visit', 'Visite'),
  deadline('deadline', 'Échéance'),
  reminder('reminder', 'Rappel');

  static EventKind parse(String value) {
    for (final kind in values) {
      if (kind.key == value) return kind;
    }
    throw FormatException('Type d’événement inconnu : $value');
  }
}

enum Recurrence(final String key, final String label) {
  none('none', 'Aucune'),
  weekly('weekly', 'Chaque semaine'),
  monthly('monthly', 'Chaque mois'),
  yearly('yearly', 'Chaque année');

  static Recurrence parse(String value) {
    for (final recurrence in values) {
      if (recurrence.key == value) return recurrence;
    }
    throw FormatException('Récurrence inconnue : $value');
  }
}

enum TaskStatus(final String key, final String label) {
  open('open', 'Ouverte'),
  done('done', 'Terminée'),
  cancelled('cancelled', 'Annulée');

  static TaskStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut de tâche inconnu : $value');
  }
}

enum TaskPriority(final String key, final String label, final int rank) {
  urgent('urgent', 'Urgente', 0),
  normal('normal', 'Normale', 1),
  low('low', 'Basse', 2);

  static TaskPriority parse(String value) {
    for (final priority in values) {
      if (priority.key == value) return priority;
    }
    throw FormatException('Priorité de tâche inconnue : $value');
  }
}

enum TaskFilter(final String key, final String label) {
  all('all', 'Toutes'),
  open('open', 'Ouvertes'),
  overdue('overdue', 'En retard'),
  done('done', 'Terminées'),
  cancelled('cancelled', 'Annulées'),
}

enum MemberStatus(final String key) {
  invited('invited'),
  active('active'),
  disabled('disabled');

  static MemberStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut de membre inconnu : $value');
  }
}

enum VisitStatus(final String key, final String label) {
  proposed('proposed', 'Proposée'),
  confirmed('confirmed', 'Confirmée'),
  rescheduleRequested('reschedule_requested', 'Report demandé'),
  done('done', 'Effectuée'),
  cancelled('cancelled', 'Annulée'),
  noShow('no_show', 'Absent');

  static VisitStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut de visite inconnu : $value');
  }
}

/// Créneau d'une journée : matin avant 12 h, après-midi de 12 h à 18 h,
/// soirée à partir de 18 h. Les visites d'intervention n'ont pas d'heure.
enum DaySlot(final String key, final String label, final int startMinutes) {
  morning('morning', 'Matin', 480),
  afternoon('afternoon', 'Après-midi', 720),
  evening('evening', 'Soirée', 1080);

  static DaySlot parse(String value) {
    for (final slot in values) {
      if (slot.key == value) return slot;
    }
    throw FormatException('Créneau inconnu : $value');
  }

  static DaySlot ofHour(int hour) => hour < 12
      ? morning
      : hour < 18
      ? afternoon
      : evening;
}
