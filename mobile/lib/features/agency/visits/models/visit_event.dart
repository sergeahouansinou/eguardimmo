import '../../../../core/utils/json_reader.dart';
import 'visit_status.dart';

class const VisitEvent({
  required final String id,
  required final String kind,
  required final String title,
  required final DateTime startsOn,
  required final bool allDay,
  required final String recurrence,
  required final VisitStatus status,
  required final int lockVersion,
  final String? notes,
  final String? startTime,
  final String? timezone,
  final DateTime? recurrenceUntil,
  final int? reminderOffsetMinutes,
  final String? propertyId,
  final String? unitId,
  final String? leaseId,
  final DateTime? cancelledAt,
  final int? durationMinutes,
  final String? report,
  final DateTime? reportedAt,
  final String? prospectName,
  final String? prospectPhone,
  final String? prospectEmail,
}) {
  factory VisitEvent.fromJson(Map<String, Object?> json) => VisitEvent(
    id: Json.string(json, 'id'),
    kind: Json.string(json, 'kind'),
    title: Json.string(json, 'title'),
    notes: Json.stringOrNull(json, 'notes'),
    startsOn: Json.day(json, 'starts_on'),
    startTime: Json.stringOrNull(json, 'start_time'),
    timezone: Json.stringOrNull(json, 'timezone'),
    allDay: Json.boolean(json, 'all_day'),
    recurrence: Json.string(json, 'recurrence'),
    recurrenceUntil: json['recurrence_until'] == null
        ? null
        : Json.day(json, 'recurrence_until'),
    reminderOffsetMinutes: Json.integerOrNull(json, 'reminder_offset_minutes'),
    propertyId: Json.stringOrNull(json, 'property_id'),
    unitId: Json.stringOrNull(json, 'unit_id'),
    leaseId: Json.stringOrNull(json, 'lease_id'),
    cancelledAt: Json.dateOrNull(json, 'cancelled_at'),
    lockVersion: Json.integer(json, 'lock_version'),
    durationMinutes: Json.integerOrNull(json, 'duration_minutes'),
    status: VisitStatus.parseOrPlanned(json['visit_status']),
    report: Json.stringOrNull(json, 'visit_report'),
    reportedAt: Json.dateOrNull(json, 'visit_reported_at'),
    prospectName: Json.stringOrNull(json, 'prospect_name'),
    prospectPhone: Json.stringOrNull(json, 'prospect_phone'),
    prospectEmail: Json.stringOrNull(json, 'prospect_email'),
  );

  bool get isVisit => kind == 'visit';
  bool get isCancelled => cancelledAt != null;
  bool get isRecurring => recurrence != 'none';

  bool get canConfirm =>
      isVisit && !isCancelled && status == VisitStatus.planned;
  bool get canCancel => isVisit && !isCancelled && !status.hasOutcome;
  bool get canEdit => isVisit && !isCancelled;
}

class const VisitDetail({
  required final VisitEvent event,
  final String? propertyName,
  final String? unitReference,
}) {
  String? get place {
    final parts = [?propertyName, ?unitReference];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
