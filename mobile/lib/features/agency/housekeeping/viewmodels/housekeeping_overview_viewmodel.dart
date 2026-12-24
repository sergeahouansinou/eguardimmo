import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../models/housekeeping_enums.dart';
import '../models/housekeeping_room.dart';
import '../models/housekeeping_task.dart';
import '../services/housekeeping_service.dart';

enum HousekeepingTab(final String label) {
  tasks('Tâches'),
  rooms('Chambres'),
  stats('Stats'),
}

class const CleaningOverview({
  required final List<CleaningTask> tasks,
  required final List<CleaningRoom> rooms,
  required final CleaningStats stats,
}) {
  int roomCount(RoomCondition condition) =>
      rooms.where((room) => room.condition == condition).length;
}

/// Vue commune de « Ménage » et d'« Entretiens » : mêmes tâches, chambres et
/// bilan, deux présentations.
class HousekeepingOverviewViewModel(
  final HousekeepingService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<CleaningOverview>
    with IdempotentWrites<CleaningOverview> {
  HousekeepingTab _tab = HousekeepingTab.tasks;
  CleaningStatus? _status;
  RoomCondition? _roomFilter;
  String _search = '';
  int _lastAssigned = 0;

  HousekeepingTab get tab => _tab;
  CleaningStatus? get status => _status;
  RoomCondition? get roomFilter => _roomFilter;
  String get search => _search;
  int get lastAssigned => _lastAssigned;

  @override
  Future<CleaningOverview> fetch() async {
    final (tasks, rooms, stats) = await (
      _service.tasks(organization, status: _status),
      _service.rooms(organization),
      _service.stats(organization),
    ).read;
    return CleaningOverview(tasks: tasks, rooms: rooms, stats: stats);
  }

  List<CleaningTask> visibleTasks(CleaningOverview overview) => [
    for (final task in overview.tasks)
      if (task.matches(_search)) task,
  ];

  List<CleaningRoom> visibleRooms(CleaningOverview overview) => [
    for (final room in overview.rooms)
      if (_roomFilter == null || room.condition == _roomFilter) room,
  ];

  void selectTab(HousekeepingTab value) {
    if (value == _tab) return;
    _tab = value;
    notifySafely();
  }

  void toggleRoomFilter(RoomCondition value) {
    _roomFilter = _roomFilter == value ? null : value;
    notifySafely();
  }

  void setSearch(String value) {
    if (value == _search) return;
    _search = value;
    notifySafely();
  }

  Future<void> selectStatus(CleaningStatus? value) {
    if (value == _status) return Future.value();
    _status = value;
    return load(keepPrevious: false);
  }

  Future<WriteResult> autoAssign() async {
    final result = await write('auto-assign', (_) async {
      _lastAssigned = await _service.autoAssign(organization);
    });
    if (result is WriteDone) await load();
    return result;
  }
}
