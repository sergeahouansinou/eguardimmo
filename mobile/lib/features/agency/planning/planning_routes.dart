import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'models/planning_event.dart';
import 'models/planning_task.dart';
import 'planning_route_names.dart';
import 'screens/agenda_screen.dart';
import 'screens/event_form_screen.dart';
import 'screens/event_screen.dart';
import 'screens/task_form_screen.dart';
import 'screens/task_screen.dart';
import 'screens/tasks_screen.dart';
import 'screens/team_assignment_screen.dart';
import 'screens/team_planning_screen.dart';
import 'screens/team_service_screen.dart';
import 'screens/team_unavailability_screen.dart';
import 'services/planning_lookup_service.dart';
import 'services/planning_service.dart';
import 'services/team_planning_service.dart';
import 'viewmodels/agenda_viewmodel.dart';
import 'viewmodels/event_form_viewmodel.dart';
import 'viewmodels/event_viewmodel.dart';
import 'viewmodels/task_form_viewmodel.dart';
import 'viewmodels/task_viewmodel.dart';
import 'viewmodels/tasks_viewmodel.dart';
import 'viewmodels/team_detail_viewmodels.dart';
import 'viewmodels/team_forms_viewmodel.dart';
import 'viewmodels/team_lists_viewmodels.dart';
import 'viewmodels/team_week_viewmodel.dart';

Widget? planningPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyPlanningHome => _page(
    (organization) => [
      ChangeNotifierProvider(
        create: (c) => AgendaViewModel(
          c.read<PlanningService>(),
          organization,
          c.read<AppClock>(),
        )..load(),
      ),
    ],
    const AgendaScreen(),
  ),
  RouteName.agencyPlanningEvent => resourcePage(arguments, _event),
  RouteName.agencyPlanningEventForm => switch (arguments) {
    null => _eventForm(null),
    ItemArgs<PlanningEvent>(:final item) => _eventForm(item),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyTasks => _page(
    (organization) => [
      ChangeNotifierProvider(
        create: (c) => TasksViewModel(
          c.read<PlanningService>(),
          c.read<PlanningLookupService>(),
          organization,
        )..load(),
      ),
    ],
    const TasksScreen(),
  ),
  RouteName.agencyTask => resourcePage(arguments, _task),
  RouteName.agencyTaskForm => switch (arguments) {
    null => _taskForm(null),
    ItemArgs<PlanningTask>(:final item) => _taskForm(item),
    _ => const RouteErrorScreen(),
  },
  PlanningRoutes.team => _page(
    (organization) => [
      ChangeNotifierProvider(
        create: (c) => TeamWeekViewModel(
          c.read<TeamPlanningService>(),
          c.read<PlanningService>(),
          organization,
          c.read<AppClock>(),
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (c) =>
            TeamServicesViewModel(c.read<TeamPlanningService>(), organization)
              ..load(),
      ),
      ChangeNotifierProvider(
        create: (c) => TeamUnavailabilitiesViewModel(
          c.read<TeamPlanningService>(),
          organization,
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (c) => TeamStatsViewModel(
          c.read<TeamPlanningService>(),
          c.read<PlanningService>(),
          organization,
          c.read<AppClock>(),
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (c) => TeamFormsViewModel(
          c.read<TeamPlanningService>(),
          c.read<PlanningLookupService>(),
          organization,
        ),
      ),
    ],
    const TeamPlanningScreen(),
  ),
  PlanningRoutes.service => resourcePage(
    arguments,
    (id) => _page(
      (organization) => [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) => TeamServiceViewModel(
            c.read<TeamPlanningService>(),
            organization,
            id,
          )..load(),
        ),
      ],
      const TeamServiceScreen(),
    ),
  ),
  PlanningRoutes.assignment => resourcePage(
    arguments,
    (id) => _page(
      (organization) => [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) => TeamAssignmentViewModel(
            c.read<TeamPlanningService>(),
            organization,
            id,
          )..load(),
        ),
      ],
      const TeamAssignmentScreen(),
    ),
  ),
  PlanningRoutes.unavailability => resourcePage(
    arguments,
    (id) => _page(
      (organization) => [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) => TeamUnavailabilityViewModel(
            c.read<TeamPlanningService>(),
            organization,
            id,
          )..load(),
        ),
      ],
      const TeamUnavailabilityScreen(),
    ),
  ),
  _ => null,
};

Widget _page(
  List<SingleChildWidget> Function(String organization) providers,
  Widget child,
) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider<PlanningService>(
          create: (c) => PlanningService(c.read<ApiClient>()),
        ),
        Provider<TeamPlanningService>(
          create: (c) => TeamPlanningService(c.read<ApiClient>()),
        ),
        Provider<PlanningLookupService>(
          create: (c) => PlanningLookupService(c.read<ApiClient>()),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
                ..load(),
        ),
        ...providers(organization),
      ],
      child: child,
    ),
  ),
);

Widget _event(String id) => _page(
  (organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) => EventViewModel(
        c.read<PlanningService>(),
        c.read<PlanningLookupService>(),
        organization,
        id,
      )..load(),
    ),
  ],
  const EventScreen(),
);

Widget _eventForm(PlanningEvent? initial) => _page(
  (organization) => [
    ChangeNotifierProvider(
      create: (c) => EventFormViewModel(
        c.read<PlanningService>(),
        c.read<PlanningLookupService>(),
        organization,
        initial: initial,
      )..load(),
    ),
  ],
  EventFormScreen(initial: initial),
);

Widget _task(String id) => _page(
  (organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) =>
          TaskViewModel(c.read<PlanningService>(), organization, id)..load(),
    ),
  ],
  const TaskScreen(),
);

Widget _taskForm(PlanningTask? initial) => _page(
  (organization) => [
    ChangeNotifierProvider(
      create: (c) => TaskFormViewModel(
        c.read<PlanningService>(),
        c.read<PlanningLookupService>(),
        organization,
        initial: initial,
      )..load(),
    ),
  ],
  TaskFormScreen(initial: initial),
);
