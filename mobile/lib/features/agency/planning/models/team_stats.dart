import '../../../../core/utils/json_reader.dart';

class const TeamStats({
  required final int servicesTotal,
  required final int servicesPublished,
  required final int servicesDraft,
  required final int assignmentsTotal,
  required final int assignmentsInRange,
  required final int collaboratorsActive,
  required final int unavailabilitiesTotal,
  required final int unavailabilitiesPending,
}) {
  factory TeamStats.fromJson(Map<String, Object?> json) {
    final services = Json.child(json, 'services');
    final assignments = Json.child(json, 'assignments');
    final unavailabilities = Json.child(json, 'unavailabilities');
    return TeamStats(
      servicesTotal: Json.integer(services, 'total'),
      servicesPublished: Json.integer(services, 'published'),
      servicesDraft: Json.integer(services, 'draft'),
      assignmentsTotal: Json.integer(assignments, 'total'),
      assignmentsInRange: Json.integer(assignments, 'in_range'),
      collaboratorsActive: Json.integer(assignments, 'collaborators_active'),
      unavailabilitiesTotal: Json.integer(unavailabilities, 'total'),
      unavailabilitiesPending: Json.integer(unavailabilities, 'pending'),
    );
  }
}
