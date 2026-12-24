import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/housekeeping_task.dart';
import '../services/housekeeping_service.dart';

class CleaningTaskViewModel(
  final HousekeepingService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<CleaningTask> with IdempotentWrites<CleaningTask> {
  @override
  Future<CleaningTask> fetch() => _service.task(organization, id);

  Future<WriteResult> perform(TaskAction action) =>
      _write(action.path, () => _service.transition(organization, id, action));

  Future<WriteResult> toggleItem(ChecklistItem item) => _write(
    'item|${item.id}|${!item.done}',
    () => _service.setItem(organization, id, item.id, done: !item.done),
  );

  /// Le serveur renvoie la tâche à jour ; sur un 409 (état modifié entre-temps)
  /// elle est relue : l'écran n'affiche que l'état du serveur.
  Future<WriteResult> _write(
    String fingerprint,
    Future<CleaningTask> Function() send,
  ) async {
    CleaningTask? updated;
    final result = await write(fingerprint, (_) async {
      updated = await send();
    });
    switch (result) {
      case WriteDone() when updated != null:
        replaceData(updated!);
      case WriteRefused(status: 409):
        await load();
      case _:
        break;
    }
    return result;
  }
}
