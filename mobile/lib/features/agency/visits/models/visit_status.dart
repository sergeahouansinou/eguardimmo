enum VisitStatus(final String key, final String label) {
  planned('planned', 'Planifiée'),
  confirmed('confirmed', 'Confirmée'),
  done('done', 'Effectuée'),
  noShow('no_show', 'Absent');

  static VisitStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut de visite inconnu : $value');
  }

  static VisitStatus parseOrPlanned(Object? value) => switch (value) {
    null => planned,
    final String text => parse(text),
    _ => throw const FormatException(
      '« visit_status » : texte ou null attendu',
    ),
  };

  bool get hasOutcome => this == done || this == noShow;
}

abstract final class VisitChoices() {
  static const durations = [15, 30, 45, 60, 90];
  static const reminders = [null, 60, 1440];

  static String duration(int minutes) {
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0
        ? '$hours h'
        : '$hours h ${rest.toString().padLeft(2, '0')}';
  }

  static String reminder(int? minutes) => switch (minutes) {
    null => 'Aucun rappel',
    60 => '1 h avant',
    1440 => '24 h avant',
    final other => '$other min avant',
  };
}
