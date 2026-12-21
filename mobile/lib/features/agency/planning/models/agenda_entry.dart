import 'intervention_visit.dart';
import 'planning_enums.dart';
import 'planning_event.dart';
import 'planning_task.dart';

enum AgendaLayer(final String label) {
  all('Tout'),
  events('Événements'),
  visits('Visites'),
  tasks('Tâches');

  bool includes(AgendaEntry entry) => switch (this) {
    all => true,
    events => entry is EventEntry,
    visits => entry is VisitEntry,
    tasks => entry is TaskEntry,
  };
}

/// Entrée de l'agenda fusionné : événement, visite d'intervention ou tâche.
sealed class const AgendaEntry() {
  String get key;
  DateTime get day;
  String get title;

  /// Créneau de la journée ; absent pour une journée entière et une tâche.
  DaySlot? get slot;

  /// Ordre dans la journée : journée entière, puis heures et créneaux, puis
  /// les tâches à échéance.
  int get sortMinutes;
}

final class const EventEntry(final EventOccurrence occurrence)
    extends AgendaEntry {
  @override
  String get key =>
      'event:${occurrence.eventId}:${occurrence.occurrenceOn.toIso8601String()}';

  @override
  DateTime get day => occurrence.occurrenceOn;

  @override
  String get title => occurrence.title;

  int? get startMinutes {
    final time = occurrence.startTime;
    if (occurrence.allDay || time == null) return null;
    return int.parse(time.substring(0, 2)) * 60 + int.parse(time.substring(3));
  }

  @override
  DaySlot? get slot =>
      startMinutes == null ? null : DaySlot.ofHour(startMinutes! ~/ 60);

  @override
  int get sortMinutes => startMinutes ?? -1;
}

final class const VisitEntry(final InterventionVisit visit)
    extends AgendaEntry {
  @override
  String get key => 'visit:${visit.visitId}';

  @override
  DateTime get day => visit.day;

  @override
  String get title => visit.title;

  @override
  DaySlot get slot => visit.slot;

  @override
  int get sortMinutes => visit.slot.startMinutes;
}

final class const TaskEntry(final PlanningTask task) extends AgendaEntry {
  @override
  String get key => 'task:${task.id}';

  @override
  DateTime get day => task.dueOn;

  @override
  String get title => task.title;

  @override
  DaySlot? get slot => null;

  @override
  int get sortMinutes => 24 * 60;
}

abstract final class AgendaMerge() {
  static List<AgendaEntry> merge({
    required List<EventOccurrence> events,
    required List<InterventionVisit> visits,
    required List<PlanningTask> tasks,
    required DateTime from,
    required DateTime to,
  }) {
    bool inside(DateTime day) => !day.isBefore(from) && day.isBefore(to);
    final entries = <AgendaEntry>[
      for (final event in events)
        if (inside(event.occurrenceOn)) EventEntry(event),
      for (final visit in visits)
        if (!visit.isCancelled && inside(visit.day)) VisitEntry(visit),
      for (final task in tasks)
        if (task.status != TaskStatus.cancelled && inside(task.dueOn))
          TaskEntry(task),
    ];
    final order = {for (var i = 0; i < entries.length; i++) entries[i].key: i};
    entries.sort((a, b) {
      final byDay = a.day.compareTo(b.day);
      if (byDay != 0) return byDay;
      final byTime = a.sortMinutes.compareTo(b.sortMinutes);
      return byTime != 0 ? byTime : order[a.key]!.compareTo(order[b.key]!);
    });
    return entries;
  }
}
