import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/planning_member.dart';
import '../models/team_assignment.dart';
import '../models/team_service.dart';
import '../models/team_unavailability.dart';
import '../services/planning_lookup_service.dart';
import '../services/team_planning_service.dart';
import 'parallel_reads.dart';

/// Choix proposés par les feuilles de création : collaborateurs actifs et
/// services publiés (les seuls auxquels on peut affecter).
class const TeamLookups({
  required final List<PlanningMember> collaborators,
  required final List<TeamService> publishedServices,
}) {}

class TeamFormsViewModel(
  final TeamPlanningService _service,
  final PlanningLookupService _lookup,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<TeamLookups> with IdempotentWrites<TeamLookups> {
  @override
  Future<TeamLookups> fetch() async {
    final results = await (
      _lookup.members(organization),
      _service.services(organization),
    ).read;
    return TeamLookups(
      collaborators: [
        for (final member in results.$1)
          if (member.isAssignable) member,
      ],
      publishedServices: [
        for (final service in results.$2)
          if (service.isPublished) service,
      ],
    );
  }

  Future<WriteResult> createService(ServiceDraft draft) =>
      write('service|${draft.fingerprint}', (_) async {
        await _service.createService(organization, draft);
      });

  Future<WriteResult> createAssignment(AssignmentDraft draft) => write(
    'assignment|${draft.serviceId}|${draft.userId}|${draft.onDate}|${draft.notes}',
    (_) async {
      await _service.createAssignment(organization, draft);
    },
  );

  Future<WriteResult> createUnavailability(UnavailabilityDraft draft) =>
      write('unavailability|${draft.userId}|${draft.type.key}|${draft.startOn}|'
          '${draft.endOn}|${draft.reason}', (_) async {
        await _service.createUnavailability(organization, draft);
      });
}
