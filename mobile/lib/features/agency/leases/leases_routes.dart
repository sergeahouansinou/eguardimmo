import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import '../leads/services/agency_leads_service.dart';
import '../models/portfolio.dart';
import '../services/agency_access_service.dart';
import '../shared/agency_scope.dart';
import '../shared/lookup_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import 'models/lease_action_args.dart';
import 'pages/lease_end_pages.dart';
import 'pages/lease_unit_choice_page.dart';
import 'screens/lease_action_screen.dart';
import 'screens/lease_create_screen.dart';
import 'screens/lease_form_screen.dart';
import 'screens/lease_screen.dart';
import 'screens/leases_screen.dart';
import 'services/lease_extras_service.dart';
import 'services/lease_follow_up_service.dart';
import 'services/leases_service.dart';
import 'viewmodels/lease_create_viewmodel.dart';
import 'viewmodels/lease_extras_viewmodel.dart';
import 'viewmodels/lease_follow_up_viewmodels.dart';
import 'viewmodels/lease_form_viewmodel.dart';
import 'viewmodels/lease_viewmodel.dart';
import 'viewmodels/leases_list_viewmodel.dart';

Widget? leasesPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyLeasesHome => agencyScope(
    providers: (context, organization) => [
      Provider(create: (c) => LeasesService(c.read<ApiClient>())),
      ChangeNotifierProvider(
        create: (c) =>
            LeasesListViewModel(c.read<LeasesService>(), organization)..load(),
      ),
      _access(organization),
    ],
    child: const LeasesScreen(),
  ),
  RouteName.agencyLease => switch (arguments) {
    final ItemArgs<AgencyLease> args when ResourceArgs(args.item.id).isValid =>
      _lease(args.item.id),
    _ => resourcePage(arguments, _lease),
  },
  RouteName.agencyLeaseForm => switch (arguments) {
    null => _create(const LeaseFormArgs()),
    final LeaseFormArgs args when args.isValid =>
      args.leaseId == null ? _create(args) : _form(args.leaseId!),
    final ResourceArgs args when args.isValid => _form(args.id),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyLeaseAction => switch (arguments) {
    final LeaseActionArgs args when args.isValid => _action(args),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyLeaseUnitChoice => leaseUnitChoicePage(arguments),
  RouteName.agencyLeaseTermination => leaseTerminationPage(arguments),
  RouteName.agencyLeaseRenewal => leaseRenewalPage(arguments),
  RouteName.agencyLeaseAttestation => leaseAttestationPage(arguments),
  _ => null,
};

SingleChildWidget _access(String organization) => ChangeNotifierProvider(
  create: (c) =>
      AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
        ..load(),
);

List<SingleChildWidget> _services() => [
  Provider(create: (c) => LeasesService(c.read<ApiClient>())),
  Provider(create: (c) => LeaseFollowUpService(c.read<ApiClient>())),
];

Widget _lease(String id) => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) => LeaseViewModel(
        c.read<LeasesService>(),
        c.read<LeaseFollowUpService>(),
        organization,
        id,
      )..load(),
    ),
    Provider(create: (c) => LeaseExtrasService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey('extras-$id'),
      create: (c) =>
          LeaseExtrasViewModel(c.read<LeaseExtrasService>(), organization, id)
            ..load(),
    ),
    ChangeNotifierProvider(
      key: ValueKey('follow-up-$id'),
      create: (c) => LeaseFollowUpViewModel(
        c.read<LeaseFollowUpService>(),
        organization,
        id,
      ),
    ),
    _access(organization),
  ],
  child: const LeaseScreen(),
);

Widget _form(String leaseId) => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    Provider(create: (c) => LookupService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      create: (c) => LeaseFormViewModel(
        c.read<LeasesService>(),
        organization,
        leaseId: leaseId,
      )..load(),
    ),
    _access(organization),
  ],
  child: const LeaseFormScreen(),
);

Widget _create(LeaseFormArgs args) => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    Provider(create: (c) => LookupService(c.read<ApiClient>())),
    Provider(create: (c) => AgencyLeadsService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      create: (c) => LeaseCreateViewModel(
        c.read<LeasesService>(),
        c.read<AgencyLeadsService>(),
        c.read<LookupService>(),
        c.read<AppClock>(),
        organization,
        initialUnit: args.unit,
        initialTenant: args.tenant,
      )..load(),
    ),
    _access(organization),
  ],
  child: const LeaseCreateScreen(),
);

Widget _action(LeaseActionArgs args) => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    ChangeNotifierProvider(
      create: (c) => LeaseViewModel(
        c.read<LeasesService>(),
        c.read<LeaseFollowUpService>(),
        organization,
        args.leaseId,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (c) => LeaseFollowUpViewModel(
        c.read<LeaseFollowUpService>(),
        organization,
        args.leaseId,
      ),
    ),
    Provider(create: (c) => LookupService(c.read<ApiClient>())),
  ],
  child: LeaseActionScreen(args: args),
);
