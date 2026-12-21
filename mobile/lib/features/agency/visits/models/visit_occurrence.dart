import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import 'visit_status.dart';

class const VisitOccurrence({
  required final String eventId,
  required final DateTime day,
  required final String title,
  required final VisitStatus status,
  required final bool allDay,
  final String? startTime,
  final int? durationMinutes,
  final String? prospectName,
  final String? propertyId,
  final String? unitId,
  final String? propertyName,
  final String? unitReference,
}) {
  factory VisitOccurrence.fromJson(Map<String, Object?> json) {
    final property = Json.childOrNull(json, 'property');
    final unit = Json.childOrNull(json, 'unit');
    return VisitOccurrence(
      eventId: Json.string(json, 'event_id'),
      day: Json.day(json, 'occurrence_on'),
      title: Json.string(json, 'title'),
      status: VisitStatus.parseOrPlanned(json['visit_status']),
      allDay: Json.boolean(json, 'all_day'),
      startTime: Json.stringOrNull(json, 'start_time'),
      durationMinutes: Json.integerOrNull(json, 'duration_minutes'),
      prospectName: Json.stringOrNull(json, 'prospect_name'),
      propertyId: Json.stringOrNull(json, 'property_id'),
      unitId: Json.stringOrNull(json, 'unit_id'),
      propertyName: property == null ? null : Json.string(property, 'name'),
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
    );
  }

  String get key => '$eventId|${Formatters.isoDate(day)}';

  String get who => prospectName ?? title;

  String? get place {
    final parts = [?propertyName, ?unitReference];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  String get when => startTime ?? 'Journée';

  int compareInTime(VisitOccurrence other) {
    final byDay = day.compareTo(other.day);
    if (byDay != 0) return byDay;
    final byTime = (startTime ?? '').compareTo(other.startTime ?? '');
    return byTime != 0 ? byTime : eventId.compareTo(other.eventId);
  }
}
