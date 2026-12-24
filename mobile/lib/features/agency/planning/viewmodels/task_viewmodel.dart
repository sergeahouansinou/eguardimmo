import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/planning_task.dart';
import '../services/planning_service.dart';

class TaskViewModel(
  final PlanningService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<PlanningTask> with IdempotentWrites<PlanningTask> {
  @override
  Future<PlanningTask> fetch() => _service.task(organization, id);

  Future<WriteResult> complete() =>
      _act('complete', () => _service.completeTask(organization, id));

  Future<WriteResult> reopen() =>
      _act('reopen', () => _service.reopenTask(organization, id));

  Future<WriteResult> cancel() =>
      _act('cancel', () => _service.cancelTask(organization, id));

  /// Après un succès, ou un 409 (état modifié entre-temps), la tâche est
  /// relue : l'écran n'affiche que l'état du serveur.
  Future<WriteResult> _act(
    String action,
    Future<PlanningTask> Function() send,
  ) async {
    final version = state.dataOrNull?.lockVersion;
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
