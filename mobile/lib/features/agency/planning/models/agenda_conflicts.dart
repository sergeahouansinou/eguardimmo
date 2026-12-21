import 'agenda_entry.dart';

enum ConflictKind(final String label, final String rule) {
  sameStart(
    'Deux événements à la même heure',
    'Deux événements qui ne durent pas toute la journée commencent à la même '
        'heure le même jour, et ils partagent un participant ou au moins l’un '
        'des deux n’a aucun participant.',
  ),
  sameSupplier(
    'Même prestataire, même créneau',
    'Deux visites d’intervention du même prestataire tombent le même jour, '
        'au même créneau (matin, après-midi ou soirée). Les visites annulées '
        'sont ignorées.',
  ),
  visitAndEvent(
    'Visite et événement au même créneau',
    'Une visite d’intervention et un événement horaire tombent le même jour '
        'dans le même créneau : matin avant 12 h, après-midi de 12 h à 18 h, '
        'soirée à partir de 18 h. Un événement sur toute la journée n’est pas '
        'concerné.',
  ),
}

class const AgendaConflict({
  required final ConflictKind kind,
  required final DateTime day,
  required final String firstKey,
  required final String secondKey,
  required final String firstTitle,
  required final String secondTitle,
}) {}

class const ConflictReport(final List<AgendaConflict> conflicts) {
  static const none = ConflictReport([]);

  int get count => conflicts.length;

  bool get isEmpty => conflicts.isEmpty;

  List<AgendaConflict> of(String entryKey) => [
    for (final conflict in conflicts)
      if (conflict.firstKey == entryKey || conflict.secondKey == entryKey)
        conflict,
  ];

  bool concerns(String entryKey) => of(entryKey).isNotEmpty;
}

/// Détection côté application : le serveur ne signale aucun chevauchement.
abstract final class ConflictDetector() {
  static ConflictReport detect(List<AgendaEntry> entries) {
    final conflicts = <AgendaConflict>[];
    for (var i = 0; i < entries.length; i++) {
      for (var j = i + 1; j < entries.length; j++) {
        final a = entries[i];
        final b = entries[j];
        if (a.day != b.day) continue;
        final kind = _kindOf(a, b);
        if (kind == null) continue;
        conflicts.add(
          AgendaConflict(
            kind: kind,
            day: a.day,
            firstKey: a.key,
            secondKey: b.key,
            firstTitle: a.title,
            secondTitle: b.title,
          ),
        );
      }
    }
    return ConflictReport(conflicts);
  }

  static ConflictKind? _kindOf(AgendaEntry a, AgendaEntry b) {
    if (a is EventEntry && b is EventEntry) {
      return _sameStart(a, b) ? ConflictKind.sameStart : null;
    }
    if (a is VisitEntry && b is VisitEntry) {
      return _sameSupplier(a, b) ? ConflictKind.sameSupplier : null;
    }
    final mixed =
        (a is VisitEntry && b is EventEntry) ||
        (a is EventEntry && b is VisitEntry);
    return mixed && a.slot != null && a.slot == b.slot
        ? ConflictKind.visitAndEvent
        : null;
  }

  static bool _sameStart(EventEntry a, EventEntry b) {
    final first = a.occurrence;
    final second = b.occurrence;
    if (first.allDay || second.allDay) return false;
    if (first.startTime != second.startTime) return false;
    if (first.attendees.isEmpty || second.attendees.isEmpty) return true;
    final keys = {for (final attendee in first.attendees) attendee.key};
    return second.attendees.any((attendee) => keys.contains(attendee.key));
  }

  static bool _sameSupplier(VisitEntry a, VisitEntry b) {
    if (a.visit.slot != b.visit.slot) return false;
    final firstId = a.visit.supplierId;
    final secondId = b.visit.supplierId;
    if (firstId != null && firstId == secondId) return true;
    final firstName = _normalized(a.visit.supplierName);
    return firstName != null && firstName == _normalized(b.visit.supplierName);
  }

  static String? _normalized(String? name) {
    final text = name?.trim().toLowerCase();
    return text == null || text.isEmpty ? null : text;
  }
}
