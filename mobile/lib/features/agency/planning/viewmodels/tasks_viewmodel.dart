import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/planning_enums.dart';
import '../models/planning_member.dart';
import '../models/planning_task.dart';
import '../services/planning_lookup_service.dart';
import '../services/planning_service.dart';

/// Liste des tâches d'un onglet, avec sélection multiple et actions groupées
/// (tout-ou-rien côté serveur : un échec n'applique rien).
class TasksViewModel(
  final PlanningService _service,
  final PlanningLookupService _lookup,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<TaskList> with IdempotentWrites<TaskList> {
  static const bulkLimit = 100;

  TaskTab _tab = TaskTab.mine;
  final Set<String> _selected = {};

  TaskTab get tab => _tab;
  Set<String> get selected => Set.unmodifiable(_selected);
  bool get selecting => _selected.isNotEmpty;

  @override
  Future<TaskList> fetch() => _service.tasks(organization, tab: _tab);

  Future<List<PlanningMember>> assignableMembers() async => [
    for (final member in await _lookup.members(organization))
      if (member.isAssignable) member,
  ];

  Future<void> selectTab(TaskTab tab) {
    if (tab == _tab) return Future.value();
    _tab = tab;
    _selected.clear();
    return load(keepPrevious: false);
  }

  void toggle(String taskId) {
    if (!_selected.remove(taskId)) _selected.add(taskId);
    notifySafely();
  }

  void clearSelection() {
    _selected.clear();
    notifySafely();
  }

  Future<WriteResult> complete(PlanningTask task) =>
      _after('complete|${task.id}', () async {
        await _service.completeTask(organization, task.id);
      });

  Future<WriteResult> completeSelected() =>
      _bulk('complete', (ids) => _service.bulkComplete(organization, ids));

  Future<WriteResult> postponeSelected(DateTime dueOn) => _bulk(
    'postpone|$dueOn',
    (ids) => _service.bulkPostpone(organization, ids, dueOn),
  );

  Future<WriteResult> assignSelected(String assigneeUserId) => _bulk(
    'assign|$assigneeUserId',
    (ids) => _service.bulkAssign(organization, ids, assigneeUserId),
  );

  Future<WriteResult> _bulk(
    String action,
    Future<int> Function(List<String> ids) send,
  ) {
    final ids = _selected.toList()..sort();
    if (ids.length > bulkLimit) {
      return Future.value(
        const WriteRefused(
          'Sélectionnez 100 tâches au plus pour une action groupée.',
        ),
      );
    }
    return _after('$action|${ids.join(',')}', () async {
      await send(ids);
      _selected.clear();
    });
  }

  Future<WriteResult> _after(
    String fingerprint,
    Future<void> Function() send,
  ) async {
    final result = await write(fingerprint, (_) async {
      await send();
    });
    final stale =
        result is WriteRefused &&
        (result.status == 409 || result.status == 404);
    if (result is WriteDone || stale) {
      await load();
      final present = {
        for (final task in state.dataOrNull?.tasks ?? const <PlanningTask>[])
          task.id,
      };
      _selected.retainAll(present);
      notifySafely();
    }
    return result;
  }
}
