import '../../../../core/utils/formatters.dart';
import 'planning_enums.dart';
import 'planning_parts.dart';

/// Contenu complet d'un événement tel que le formulaire le saisit. Le
/// serveur valide et fait foi ; le corps envoyé porte tous les champs
/// modifiables, un champ vide étant envoyé à `null`.
class const EventDraft({
  required final EventKind kind,
  required final String title,
  required final DateTime startsOn,
  required final Recurrence recurrence,
  required final List<EventAttendee> attendees,
  final String? notes,
  final String? startTime,
  final DateTime? recurrenceUntil,
  final int? reminderOffsetMinutes,
  final String? propertyId,
  final String? unitId,
  final String? leaseId,
}) {
  Map<String, Object?> toJson() => {
    'kind': kind.key,
    'title': title,
    'notes': notes,
    'starts_on': Formatters.isoDate(startsOn),
    'start_time': startTime,
    'recurrence': recurrence.key,
    'recurrence_until': recurrenceUntil == null
        ? null
        : Formatters.isoDate(recurrenceUntil!),
    'reminder_offset_minutes': reminderOffsetMinutes,
    'property_id': propertyId,
    'unit_id': unitId,
    'lease_id': leaseId,
    'attendees': [for (final attendee in attendees) attendee.toJson()],
  };

  String get fingerprint => toJson().toString();
}

class const TaskDraft({
  required final String title,
  required final DateTime dueOn,
  required final TaskPriority priority,
  final String? assigneeUserId,
  final int? remindDaysBefore,
  final String? propertyId,
  final String? unitId,
  final String? leaseId,
}) {
  Map<String, Object?> toJson() => {
    'title': title,
    'due_on': Formatters.isoDate(dueOn),
    'assignee_user_id': assigneeUserId,
    'priority': priority.key,
    'remind_days_before': remindDaysBefore,
    'property_id': propertyId,
    'unit_id': unitId,
    'lease_id': leaseId,
  };

  String get fingerprint => toJson().toString();
}
