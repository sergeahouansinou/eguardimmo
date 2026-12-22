import '../../../../core/utils/json_reader.dart';
import 'team_enums.dart';
import 'team_person.dart';

class const TeamUnavailability({
  required final String id,
  required final UnavailabilityType type,
  required final DateTime startOn,
  required final DateTime endOn,
  required final int days,
  required final bool isApproved,
  required final TeamPerson collaborator,
  required final TeamPerson createdBy,
  final String? reason,
  final TeamPerson? approvedBy,
  final DateTime? approvedAt,
  final DateTime? createdAt,
}) {
  factory TeamUnavailability.fromJson(Map<String, Object?> json) {
    final approvedBy = Json.childOrNull(json, 'approved_by');
    return TeamUnavailability(
      id: Json.string(json, 'id'),
      type: UnavailabilityType.parse(Json.string(json, 'type')),
      startOn: Json.day(json, 'start_on'),
      endOn: Json.day(json, 'end_on'),
      days: Json.integer(json, 'days'),
      reason: Json.stringOrNull(json, 'reason'),
      isApproved: Json.boolean(json, 'is_approved'),
      collaborator: TeamPerson.fromJson(Json.child(json, 'collaborator')),
      approvedBy: approvedBy == null ? null : TeamPerson.fromJson(approvedBy),
      approvedAt: Json.dateOrNull(json, 'approved_at'),
      createdBy: TeamPerson.fromJson(Json.child(json, 'created_by')),
      createdAt: Json.dateOrNull(json, 'created_at'),
    );
  }

  bool covers(DateTime day) => !day.isBefore(startOn) && !day.isAfter(endOn);

  bool get isSingleDay => startOn == endOn;
}

class const UnavailabilityDraft({
  required final String userId,
  required final UnavailabilityType type,
  required final DateTime startOn,
  required final DateTime endOn,
  final String? reason,
}) {
  Map<String, Object?> toJson(String startIso, String endIso) => {
    'user_id': userId,
    'type': type.key,
    'start_on': startIso,
    'end_on': endIso,
    'reason': ?reason,
  };
}
