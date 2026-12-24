import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/planning_enums.dart';
import '../models/planning_member.dart';
import '../models/planning_task.dart';
import '../services/planning_lookup_service.dart';
import '../services/planning_service.dart';

/// Liste des tâches : filtre de statut, « Mes tâches », recherche, sélection
/// multiple et actions groupées (tout-ou-rien côté serveur).
class TasksViewModel(
  final PlanningService _service,
  final PlanningLookupService _lookup,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<PlanningTask>>
    with IdempotentWrites<List<PlanningTask>> {
  static const bulkLimit = 100;

  TaskFilter _filter = TaskFilter.all;
  bool _mineOnly = false;
  String _query = '';
  bool _selecting = false;
  final Set<String> _selected = {};

  TaskFilter get filter => _filter;
  bool get mineOnly => _mineOnly;
  String get query => _query;
  bool get selecting => _selecting;
  Set<String> get selected => Set.unmodifiable(_selected);

  @override
  Future<List<PlanningTask>> fetch() async {
    final tasks = await _service.tasks(
      organization,
      filter: _filter,
      mineOnly: _mineOnly,
      query: _query,
    );
    return sorted(tasks);
  }

  static List<PlanningTask> sorted(List<PlanningTask> tasks) {
    int rank(PlanningTask task) => switch (task.status) {
      TaskStatus.open => 0,
      TaskStatus.done => 1,
      TaskStatus.cancelled => 2,
    };
    return [...tasks]..sort((a, b) {
      final byStatus = rank(a).compareTo(rank(b));
      return byStatus != 0 ? byStatus : a.dueOn.compareTo(b.dueOn);
    });
  }

  Future<List<PlanningMember>> assignableMembers() async => [
    for (final member in await _lookup.members(organization))
      if (member.isAssignable) member,
  ];

  Future<void> setFilter(TaskFilter filter) {
    if (filter == _filter) return Future.value();
    _filter = filter;
    return _reload();
  }

  Future<void> setMineOnly({required bool value}) {
    if (value == _mineOnly) return Future.value();
    _mineOnly = value;
    return _reload();
  }

  Future<void> setQuery(String query) {
    if (query.trim() == _query) return Future.value();
    _query = query.trim();
    return _reload();
  }

  void toggleSelecting() {
    _selecting = !_selecting;
    _selected.clear();
    notifySafely();
  }

  void toggle(String taskId) {
    if (!_selected.remove(taskId)) _selected.add(taskId);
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

  Future<void> _reload() {
    _selected.clear();
    return load(keepPrevious: false);
  }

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
      _selecting = false;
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
        for (final task in state.dataOrNull ?? const <PlanningTask>[]) task.id,
      };
      _selected.retainAll(present);
      notifySafely();
    }
    return result;
  }
}
