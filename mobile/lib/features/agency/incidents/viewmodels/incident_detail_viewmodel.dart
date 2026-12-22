import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../planning/models/planning_member.dart';
import '../../planning/services/planning_lookup_service.dart';
import '../models/incident.dart';
import '../models/incident_drafts.dart';
import '../models/incident_enums.dart';
import '../services/incidents_service.dart';

class IncidentDetailViewModel(
  final IncidentsService _service,
  final PlanningLookupService _lookup,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<IncidentDetail>
    with IdempotentWrites<IncidentDetail> {
  bool _deleted = false;

  bool get deleted => _deleted;

  @override
  Future<IncidentDetail> fetch() => _service.detail(organization, id);

  Future<List<PlanningMember>> members() async => [
    for (final member in await _lookup.members(organization))
      if (member.isAssignable) member,
  ];

  Future<WriteResult> changeStatus(IncidentStatus status) {
    final detail = state.dataOrNull;
    if (detail == null) return Future.value(const WriteIgnored());
    final lock = detail.incident.lockVersion;
    return _reloading(
      write('status:$id:${status.key}:$lock', (_) async {
        await _service.changeStatus(
          organization,
          id,
          status,
          lockVersion: lock,
        );
      }),
    );
  }

  Future<WriteResult> delete() async {
    final result = await write('delete:$id', (_) async {
      await _service.delete(organization, id);
    });
    if (result is WriteDone) {
      _deleted = true;
      notifySafely();
    }
    return result;
  }

  Future<WriteResult> createTask(CorrectiveTaskDraft draft) => _reloading(
    write('task:$id:${draft.toJson()}', (key) async {
      await _service.createTask(organization, id, draft, clientId: key);
    }),
  );

  Future<WriteResult> _reloading(Future<WriteResult> pending) async {
    final result = await pending;
    final stale = result is WriteRefused && result.status == 409;
    if (result is WriteDone || stale) await load();
    return result;
  }
}
