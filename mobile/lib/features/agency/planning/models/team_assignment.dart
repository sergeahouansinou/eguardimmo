import '../../../../core/utils/json_reader.dart';
import 'team_person.dart';
import 'team_service.dart';

class const TeamAssignment({
  required final String id,
  required final DateTime onDate,
  required final TeamPerson collaborator,
  required final TeamPerson assignedBy,
  required final TeamService service,
  final String? notes,
  final DateTime? createdAt,
}) {
  factory TeamAssignment.fromJson(Map<String, Object?> json) => TeamAssignment(
    id: Json.string(json, 'id'),
    onDate: Json.day(json, 'on_date'),
    notes: Json.stringOrNull(json, 'notes'),
    collaborator: TeamPerson.fromJson(Json.child(json, 'collaborator')),
    assignedBy: TeamPerson.fromJson(Json.child(json, 'assigned_by')),
    service: TeamService.fromJson(Json.child(json, 'service')),
    createdAt: Json.dateOrNull(json, 'created_at'),
  );
}

class const AssignmentDraft({
  required final String serviceId,
  required final String userId,
  required final DateTime onDate,
  final String? notes,
}) {
  Map<String, Object?> toJson(String isoDate) => {
    'service_id': serviceId,
    'user_id': userId,
    'on_date': isoDate,
    'notes': ?notes,
  };
}
