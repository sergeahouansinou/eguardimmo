import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/planning_drafts.dart';
import '../models/planning_lookups.dart';
import '../models/planning_member.dart';
import '../models/planning_parts.dart';
import '../models/planning_task.dart';
import '../services/planning_lookup_service.dart';
import '../services/planning_service.dart';

class TaskFormViewModel(
  final PlanningService _service,
  final PlanningLookupService _lookup,
  final String organization, {
  final PlanningTask? initial,
  super.logger,
}) extends AsyncViewModel<PlanningLookups>
    with IdempotentWrites<PlanningLookups> {
  @override
  Future<PlanningLookups> fetch() async {
    late final List<PlanningMember> members;
    late final List<NamedRef> properties;
    await Future.wait([
      _lookup.members(organization).then((value) => members = value),
      _lookup.properties(organization).then((value) => properties = value),
    ]);
    return PlanningLookups(members: members, properties: properties);
  }

  Future<List<PlanningUnit>> unitsOf(String propertyId) =>
      _lookup.units(organization, propertyId);

  /// À la création, la clé d'idempotence de la demande sert de `client_id` :
  /// un renvoi après une panne réseau ne crée pas de doublon.
  Future<WriteResult> save(TaskDraft draft) {
    final current = initial;
    return write(
      '${current?.id}|${current?.lockVersion}|${draft.fingerprint}',
      (key) async {
        if (current == null) {
          await _service.createTask(organization, draft, clientId: key);
        } else {
          await _service.updateTask(
            organization,
            current.id,
            draft,
            lockVersion: current.lockVersion,
          );
        }
      },
    );
  }
}
