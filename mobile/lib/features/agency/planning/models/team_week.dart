import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import 'planning_enums.dart';
import 'planning_event.dart';
import 'planning_task.dart';
import 'team_assignment.dart';
import 'team_enums.dart';
import 'team_unavailability.dart';

class const PlanningWeek(final DateTime monday) {
  factory PlanningWeek.containing(DateTime day) => PlanningWeek(
    DateTime(day.year, day.month, day.day - (day.weekday - DateTime.monday)),
  );

  DateTime get nextMonday =>
      DateTime(monday.year, monday.month, monday.day + 7);

  DateTime get sunday => DateTime(monday.year, monday.month, monday.day + 6);

  List<DateTime> get days => [
    for (var i = 0; i < 7; i++)
      DateTime(monday.year, monday.month, monday.day + i),
  ];

  PlanningWeek shifted(int weeks) =>
      PlanningWeek(DateTime(monday.year, monday.month, monday.day + 7 * weeks));

  bool contains(DateTime day) =>
      !day.isBefore(monday) && day.isBefore(nextMonday);

  String get label {
    final format = DateFormat('d MMM', Formatters.locale);
    return '${format.format(monday)} - ${format.format(sunday)} ${monday.year}';
  }

  @override
  bool operator ==(Object other) =>
      other is PlanningWeek && other.monday == monday;

  @override
  int get hashCode => monday.hashCode;
}

sealed class const WeekItem() {
  WeekLayer get layer;
}

final class const AssignmentItem(final TeamAssignment assignment)
    extends WeekItem {
  @override
  WeekLayer get layer => WeekLayer.assignments;
}

final class const UnavailabilityItem(final TeamUnavailability unavailability)
    extends WeekItem {
  @override
  WeekLayer get layer => WeekLayer.unavailabilities;
}

final class const EventItem(final EventOccurrence occurrence) extends WeekItem {
  @override
  WeekLayer get layer => WeekLayer.events;
}

final class const TaskItem(final PlanningTask task) extends WeekItem {
  @override
  WeekLayer get layer => WeekLayer.tasks;
}

/// Contenu d'une semaine : affectations, indisponibilités, événements et
/// tâches à échéance, rangés par jour dans l'ordre de la maquette.
class const WeekPlan({
  required final PlanningWeek week,
  required final List<TeamAssignment> assignments,
  required final List<TeamUnavailability> unavailabilities,
  required final List<EventOccurrence> events,
  required final List<PlanningTask> tasks,
}) {
  List<WeekItem> itemsOf(DateTime day, WeekLayer layer) {
    bool keeps(WeekLayer own) => layer == WeekLayer.all || layer == own;
    final sameDay = [
      for (final assignment in assignments)
        if (keeps(WeekLayer.assignments) && assignment.onDate == day)
          AssignmentItem(assignment),
      for (final unavailability in unavailabilities)
        if (keeps(WeekLayer.unavailabilities) && unavailability.covers(day))
          UnavailabilityItem(unavailability),
      for (final event in events)
        if (keeps(WeekLayer.events) && event.occurrenceOn == day)
          EventItem(event),
      for (final task in tasks)
        if (keeps(WeekLayer.tasks) &&
            task.status != TaskStatus.cancelled &&
            task.dueOn == day)
          TaskItem(task),
    ];
    return sameDay;
  }

  int get eventCount =>
      events.where((e) => week.contains(e.occurrenceOn)).length;

  int get taskCount => tasks
      .where((t) => t.status != TaskStatus.cancelled && week.contains(t.dueOn))
      .length;
}
