import 'planning_event.dart';
import 'planning_parts.dart';

/// Participant d'un événement avec son nom, quand il a pu être lu.
class const AttendeeLabel({
  required final EventAttendee attendee,
  final String? name,
}) {
  String get label => name ?? 'Nom indisponible';
}

/// Événement et noms des éléments liés : un nom illisible n'empêche pas
/// d'afficher la fiche, il est signalé comme indisponible.
class const EventDetail({
  required final PlanningEvent event,
  required final List<AttendeeLabel> attendees,
  final String? propertyName,
  final String? unitReference,
}) {
  bool get hasLinkedPlace => event.propertyId != null || event.unitId != null;
}
