import '../../../../core/utils/json_reader.dart';
import 'planning_enums.dart';
import 'planning_parts.dart';

class const PlanningEvent({
  required final String id,
  required final EventKind kind,
  required final String title,
  required final DateTime startsOn,
  required final bool allDay,
  required final Recurrence recurrence,
  required final List<EventAttendee> attendees,
  required final String createdByUserId,
  required final int lockVersion,
  final String? notes,
  final String? startTime,
  final DateTime? recurrenceUntil,
  final int? reminderOffsetMinutes,
  final String? propertyId,
  final String? unitId,
  final String? leaseId,
  final DateTime? cancelledAt,
}) {
  factory PlanningEvent.fromJson(Map<String, Object?> json) => PlanningEvent(
    id: Json.string(json, 'id'),
    kind: EventKind.parse(Json.string(json, 'kind')),
    title: Json.string(json, 'title'),
    notes: Json.stringOrNull(json, 'notes'),
    startsOn: Json.day(json, 'starts_on'),
    startTime: timeOrNull(json, 'start_time'),
    allDay: Json.boolean(json, 'all_day'),
    recurrence: Recurrence.parse(Json.string(json, 'recurrence')),
    recurrenceUntil: json['recurrence_until'] == null
        ? null
        : Json.day(json, 'recurrence_until'),
    reminderOffsetMinutes: Json.integerOrNull(json, 'reminder_offset_minutes'),
    propertyId: Json.stringOrNull(json, 'property_id'),
    unitId: Json.stringOrNull(json, 'unit_id'),
    leaseId: Json.stringOrNull(json, 'lease_id'),
    attendees: [
      for (final entry in Json.list(json['attendees'], 'attendees'))
        EventAttendee.fromJson(Json.object(entry, 'participant')),
    ],
    createdByUserId: Json.string(json, 'created_by_user_id'),
    cancelledAt: Json.dateOrNull(json, 'cancelled_at'),
    lockVersion: Json.integer(json, 'lock_version'),
  );

  bool get isCancelled => cancelledAt != null;

  bool get isRecurring => recurrence != Recurrence.none;
}

class const EventOccurrence({
  required final String eventId,
  required final DateTime occurrenceOn,
  required final EventKind kind,
  required final String title,
  required final bool allDay,
  required final Recurrence recurrence,
  required final List<EventAttendee> attendees,
  required final List<NamedRef> tenants,
  final String? startTime,
  final DateTime? startsAt,
  final String? propertyId,
  final String? propertyName,
  final String? unitId,
  final String? unitReference,
  final String? leaseId,
}) {
  factory EventOccurrence.fromJson(Map<String, Object?> json) {
    final property = Json.childOrNull(json, 'property');
    final unit = Json.childOrNull(json, 'unit');
    return EventOccurrence(
      eventId: Json.string(json, 'event_id'),
      occurrenceOn: Json.day(json, 'occurrence_on'),
      kind: EventKind.parse(Json.string(json, 'kind')),
      title: Json.string(json, 'title'),
      startTime: timeOrNull(json, 'start_time'),
      allDay: Json.boolean(json, 'all_day'),
      startsAt: Json.dateOrNull(json, 'starts_at'),
      recurrence: Recurrence.parse(Json.string(json, 'recurrence')),
      propertyId: Json.stringOrNull(json, 'property_id'),
      propertyName: property == null ? null : Json.string(property, 'name'),
      unitId: Json.stringOrNull(json, 'unit_id'),
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
      leaseId: Json.stringOrNull(json, 'lease_id'),
      attendees: [
        for (final entry in Json.list(json['attendees'], 'attendees'))
          EventAttendee.fromJson(Json.object(entry, 'participant')),
      ],
      tenants: NamedRef.list(json, 'tenants'),
    );
  }

  String get placeLabel => [?propertyName, ?unitReference].join(' · ');
}
