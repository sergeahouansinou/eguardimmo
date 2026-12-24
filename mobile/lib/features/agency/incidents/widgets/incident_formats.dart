import '../../shared/planche/planche.dart';
import '../models/incident.dart';
import '../models/incident_enums.dart';

/// « il y a 2 jours », « il y a 3 semaines » : ancienneté d'un jour calendaire.
String agoLabel(DateTime day, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(DateTime(day.year, day.month, day.day)).inDays;
  if (days <= 0) return 'aujourd’hui';
  if (days == 1) return 'hier';
  if (days < 7) return 'il y a $days jours';
  if (days < 30) return _plural(days ~/ 7, 'semaine', 'semaines');
  if (days < 365) return 'il y a ${days ~/ 30} mois';
  return _plural(days ~/ 365, 'an', 'ans');
}

String _plural(int count, String one, String many) =>
    'il y a $count ${count > 1 ? many : one}';

String taskCountLabel(int count) => switch (count) {
  0 => '',
  1 => '1 tâche',
  _ => '$count tâches',
};

PlancheBadge incidentPriorityBadge(IncidentPriority priority) =>
    PlancheBadge(label: priority.label, tone: priority.tone);

PlancheBadge incidentStatusBadge(IncidentStatus status) =>
    PlancheBadge(label: status.label, tone: status.tone);

PlancheBadge incidentConditionBadge(IncidentCondition condition) =>
    PlancheBadge(label: condition.label, tone: condition.tone);

String taskStatusLabel(IncidentTask task) => switch (task.status) {
  'open' => 'Ouverte',
  'done' => 'Terminée',
  _ => 'Annulée',
};

PlancheTone taskStatusTone(IncidentTask task) => switch (task.status) {
  'open' => PlancheTone.info,
  'done' => PlancheTone.ok,
  _ => PlancheTone.neutral,
};
