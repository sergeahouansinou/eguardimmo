import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/team_enums.dart';
import '../models/team_week.dart';
import '../services/planning_service.dart';
import '../services/team_planning_service.dart';
import 'parallel_reads.dart';

/// Semaine affichée par l'onglet « Planning » : quatre lectures en parallèle,
/// le calque ne filtrant que l'affichage.
class TeamWeekViewModel(
  final TeamPlanningService _team,
  final PlanningService _planning,
  final String organization,
  final AppClock _clock, {
  super.logger,
}) extends AsyncViewModel<WeekPlan> {
  late PlanningWeek _week = PlanningWeek.containing(today);
  WeekLayer _layer = WeekLayer.all;

  PlanningWeek get week => _week;
  WeekLayer get layer => _layer;
  bool get isCurrent => _week == PlanningWeek.containing(today);

  DateTime get today {
    final now = _clock.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  Future<WeekPlan> fetch() async {
    final week = _week;
    final results = await (
      _team.assignments(organization, from: week.monday, to: week.nextMonday),
      _team.unavailabilities(
        organization,
        from: week.monday,
        to: week.nextMonday,
      ),
      _planning.occurrences(
        organization,
        from: week.monday,
        to: week.nextMonday,
      ),
      _planning.tasks(organization, dueFrom: week.monday, dueTo: week.sunday),
    ).read;
    return WeekPlan(
      week: week,
      assignments: results.$1,
      unavailabilities: results.$2,
      events: results.$3,
      tasks: results.$4,
    );
  }

  Future<void> shift(int weeks) {
    _week = _week.shifted(weeks);
    return load(keepPrevious: false);
  }

  Future<void> goToday() {
    if (isCurrent) return Future.value();
    _week = PlanningWeek.containing(today);
    return load(keepPrevious: false);
  }

  Future<void> showWeekOf(DateTime day) {
    final target = PlanningWeek.containing(day);
    if (target == _week) return load();
    _week = target;
    return load(keepPrevious: false);
  }

  void setLayer(WeekLayer layer) {
    _layer = layer;
    notifySafely();
  }
}
