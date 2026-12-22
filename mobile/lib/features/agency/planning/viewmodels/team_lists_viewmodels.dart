import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/team_enums.dart';
import '../models/team_service.dart';
import '../models/team_stats.dart';
import '../models/team_unavailability.dart';
import '../models/team_week.dart';
import '../services/planning_service.dart';
import '../services/team_planning_service.dart';
import 'parallel_reads.dart';

class TeamServicesViewModel(
  final TeamPlanningService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<TeamService>> {
  ServiceFilter _filter = ServiceFilter.all;

  ServiceFilter get filter => _filter;

  @override
  Future<List<TeamService>> fetch() => _service.services(organization);

  List<TeamService> visible(List<TeamService> all) => [
    for (final service in all)
      if (_filter.status == null || service.status == _filter.status) service,
  ];

  void setFilter(ServiceFilter filter) {
    _filter = filter;
    notifySafely();
  }
}

class TeamUnavailabilitiesViewModel(
  final TeamPlanningService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<TeamUnavailability>> {
  UnavailabilityFilter _filter = UnavailabilityFilter.all;

  UnavailabilityFilter get filter => _filter;

  @override
  Future<List<TeamUnavailability>> fetch() =>
      _service.unavailabilities(organization);

  List<TeamUnavailability> visible(List<TeamUnavailability> all) => [
    for (final item in all)
      if (_filter.isApproved == null || item.isApproved == _filter.isApproved)
        item,
  ];

  void setFilter(UnavailabilityFilter filter) {
    _filter = filter;
    notifySafely();
  }
}

class const TeamOverview({
  required final TeamStats stats,
  required final int eventCount,
  required final int taskCount,
}) {}

/// Chiffres de l'onglet « Stats » : compteurs du serveur et agenda de la
/// semaine en cours.
class TeamStatsViewModel(
  final TeamPlanningService _team,
  final PlanningService _planning,
  final String organization,
  final AppClock _clock, {
  super.logger,
}) extends AsyncViewModel<TeamOverview> {
  @override
  Future<TeamOverview> fetch() async {
    final now = _clock.now();
    final week = PlanningWeek.containing(
      DateTime(now.year, now.month, now.day),
    );
    final results = await (
      _team.stats(organization, from: week.monday, to: week.nextMonday),
      _planning.occurrences(
        organization,
        from: week.monday,
        to: week.nextMonday,
      ),
      _planning.tasks(organization, dueFrom: week.monday, dueTo: week.sunday),
    ).read;
    final plan = WeekPlan(
      week: week,
      assignments: const [],
      unavailabilities: const [],
      events: results.$2,
      tasks: results.$3,
    );
    return TeamOverview(
      stats: results.$1,
      eventCount: plan.eventCount,
      taskCount: plan.taskCount,
    );
  }
}
