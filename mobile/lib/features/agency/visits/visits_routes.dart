import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import '../services/agency_access_service.dart';
import '../shared/agency_scope.dart';
import '../shared/lookup_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import 'listings/listings_routes.dart';
import 'listings/services/leads_service.dart';
import 'listings/viewmodels/leads_viewmodel.dart';
import 'models/visit_form_args.dart';
import 'screens/visit_detail_screen.dart';
import 'screens/visit_form_screen.dart';
import 'screens/visits_home_screen.dart';
import 'services/visits_service.dart';
import 'viewmodels/visit_agendas.dart';
import 'viewmodels/visit_form_viewmodel.dart';
import 'viewmodels/visit_viewmodel.dart';

Widget? visitsPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyVisitsHome => agencyScope(
    providers: (context, organization) => [
      Provider(create: (c) => VisitsService(c.read<ApiClient>())),
      Provider(create: (c) => LeadsService(c.read<ApiClient>())),
      Provider(create: (c) => LookupService(c.read<ApiClient>())),
      Provider(
        create: (c) => VisitAgendas(
          c.read<VisitsService>(),
          organization,
          c.read<AppClock>(),
        )..start(),
        dispose: (_, agendas) => agendas.dispose(),
      ),
      ChangeNotifierProvider(
        create: (c) => LeadsViewModel(c.read<LeadsService>(), organization),
      ),
      ChangeNotifierProvider(
        create: (c) =>
            AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
              ..load(),
      ),
    ],
    child: const VisitsHomeScreen(),
  ),
  RouteName.agencyVisit => resourcePage(arguments, _visit),
  RouteName.agencyVisitForm => switch (arguments) {
    final VisitFormArgs args => agencyScope(
      providers: (context, organization) => [
        Provider(create: (c) => VisitsService(c.read<ApiClient>())),
        Provider(create: (c) => LeadsService(c.read<ApiClient>())),
        Provider(create: (c) => LookupService(c.read<ApiClient>())),
        ChangeNotifierProvider(
          create: (c) => VisitFormViewModel(
            c.read<VisitsService>(),
            c.read<LeadsService>(),
            organization,
            event: args.event,
            prefill: args.prefill,
          ),
        ),
      ],
      child: VisitFormScreen(args: args),
    ),
    _ => const RouteErrorScreen(),
  },
  _ => listingsPage(name, arguments),
};

Widget _visit(String id) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => VisitsService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) =>
          VisitViewModel(c.read<VisitsService>(), organization, id)..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    ),
  ],
  child: const VisitDetailScreen(),
);
