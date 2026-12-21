import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/planning_member.dart';
import '../models/planning_task.dart';
import '../models/task_detail.dart';
import '../services/planning_lookup_service.dart';
import '../services/planning_service.dart';

class TaskViewModel(
  final PlanningService _service,
  final PlanningLookupService _lookup,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<TaskDetail> with IdempotentWrites<TaskDetail> {
  @override
  Future<TaskDetail> fetch() async {
    final task = await _service.task(organization, id);
    final doneBy = task.doneByUserId;
    if (doneBy == null) return TaskDetail(task: task);
    String? name;
    try {
      final members = await _lookup.members(organization);
      name = _nameOf(members, doneBy);
    } on Exception catch (error) {
      logger.warning('Lecture facultative impossible : membres', error: error);
    }
    return TaskDetail(task: task, doneByName: name);
  }

  Future<WriteResult> complete() =>
      _act('complete', () => _service.completeTask(organization, id));

  Future<WriteResult> reopen() =>
      _act('reopen', () => _service.reopenTask(organization, id));

  Future<WriteResult> cancel() =>
      _act('cancel', () => _service.cancelTask(organization, id));

  String? _nameOf(List<PlanningMember> members, String userId) {
    for (final member in members) {
      if (member.userId == userId) return member.name;
    }
    return null;
  }

  /// Après un succès, ou un 409 (état modifié entre-temps), la tâche est
  /// relue : l'écran n'affiche que l'état du serveur.
  Future<WriteResult> _act(
    String action,
    Future<PlanningTask> Function() send,
  ) async {
    final version = state.dataOrNull?.task.lockVersion;
    final result = await write('$action|$version', (_) async {
      await send();
    });
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}
