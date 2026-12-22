import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/agenda_conflicts.dart';
import '../models/agenda_entry.dart';
import '../models/agenda_period.dart';
import '../models/intervention_visit.dart';
import '../models/planning_enums.dart';
import '../models/planning_event.dart';
import '../models/planning_task.dart';
import '../services/planning_service.dart';

class const AgendaData({
  required final AgendaPeriod period,
  required final List<AgendaEntry> entries,
  required final ConflictReport conflicts,
}) {}

/// Agenda fusionné : événements du planning, visites d'intervention et tâches
/// à échéance de la période. Le calque ne filtre que l'affichage ; les
/// conflits se calculent sur toutes les entrées de la période.
class AgendaViewModel(
  final PlanningService _service,
  final String organization,
  final AppClock _clock, {
  super.logger,
}) extends AsyncViewModel<AgendaData> {
  late AgendaPeriod _period = AgendaPeriod.around(
    AgendaScope.week,
    _clock.now(),
  );
  AgendaLayer _layer = AgendaLayer.all;
  EventKind? _kind;
  bool _mineOnly = false;

  AgendaPeriod get period => _period;
  AgendaLayer get layer => _layer;
  EventKind? get kind => _kind;
  bool get mineOnly => _mineOnly;
  DateTime get today {
    final now = _clock.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get isCurrent => _period.contains(today);

  @override
  Future<AgendaData> fetch() async {
    final period = _period;
    late final List<EventOccurrence> events;
    late final List<InterventionVisit> visits;
    late final List<PlanningTask> tasks;
    await Future.wait([
      _service
          .occurrences(
            organization,
            from: period.from,
            to: period.to,
            kind: _kind,
            mineOnly: _mineOnly,
          )
          .then((value) => events = value),
      _service
          .interventionVisits(organization, from: period.from, to: period.to)
          .then((value) => visits = value),
      _service
          .tasks(organization, dueFrom: period.from, dueTo: period.to)
          .then((value) => tasks = value),
    ]);
    final entries = AgendaMerge.merge(
      events: events,
      visits: visits,
      tasks: tasks,
      from: period.from,
      to: period.to,
    );
    return AgendaData(
      period: period,
      entries: entries,
      conflicts: ConflictDetector.detect(entries),
    );
  }

  Future<void> setScope(AgendaScope scope) {
    if (scope == _period.scope) return Future.value();
    _period = AgendaPeriod.around(scope, _anchor());
    return load(keepPrevious: false);
  }

  Future<void> shift(int steps) {
    _period = _period.shifted(steps);
    return load(keepPrevious: false);
  }

  Future<void> goToday() {
    _period = AgendaPeriod.around(_period.scope, today);
    return load(keepPrevious: false);
  }

  Future<void> setKind(EventKind? kind) {
    _kind = kind;
    return load();
  }

  Future<void> setMineOnly({required bool value}) {
    _mineOnly = value;
    return load();
  }

  void setLayer(AgendaLayer layer) {
    _layer = layer;
    notifySafely();
  }

  DateTime _anchor() => _period.contains(today) ? today : _period.from;
}
