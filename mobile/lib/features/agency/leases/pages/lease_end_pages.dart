import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/routes/route_error_screen.dart';
import '../../../../core/services/api_client.dart';
import '../../inspections/services/agency_inspections_service.dart';
import '../../money/rent/services/rent_read_service.dart';
import '../../shared/agency_scope.dart';
import '../models/lease_attestation_tabs.dart';
import '../screens/lease_attestation_screen.dart';
import '../screens/lease_renewal_screen.dart';
import '../screens/lease_termination_screen.dart';
import '../services/lease_attestations_service.dart';
import '../services/lease_follow_up_service.dart';
import '../services/leases_service.dart';
import '../viewmodels/lease_attestation_viewmodel.dart';
import '../viewmodels/lease_renewal_viewmodel.dart';
import '../viewmodels/lease_termination_viewmodel.dart';

/// Résiliation (94) : [ResourceArgs.tab] 0 ouvre « Résilier », 1 « Donner congé ».
Widget leaseTerminationPage(Object? arguments) => switch (arguments) {
  final ResourceArgs args when args.isValid => agencyScope(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        key: ValueKey(args.id),
        create: (c) => LeaseTerminationViewModel(
          LeasesService(c.read<ApiClient>()),
          LeaseFollowUpService(c.read<ApiClient>()),
          RentReadService(c.read<ApiClient>()),
          AgencyInspectionsService(c.read<ApiClient>()),
          organization,
          args.id,
        )..load(),
      ),
    ],
    child: LeaseTerminationScreen(initialMode: args.tab == 1 ? 1 : 0),
  ),
  _ => const RouteErrorScreen(),
};

Widget leaseRenewalPage(Object? arguments) => switch (arguments) {
  final ResourceArgs args when args.isValid => agencyScope(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        key: ValueKey(args.id),
        create: (c) => LeaseRenewalViewModel(
          LeasesService(c.read<ApiClient>()),
          organization,
          args.id,
        )..load(),
      ),
    ],
    child: const LeaseRenewalScreen(),
  ),
  _ => const RouteErrorScreen(),
};

/// Attestation (96) : [ResourceArgs.tab] est l'indice du type d'attestation.
Widget leaseAttestationPage(Object? arguments) => switch (arguments) {
  final ResourceArgs args when args.isValid => agencyScope(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        key: ValueKey(args.id),
        create: (c) => LeaseAttestationViewModel(
          LeasesService(c.read<ApiClient>()),
          RentReadService(c.read<ApiClient>()),
          LeaseAttestationsService(c.read<ApiClient>()),
          organization,
          args.id,
          AttestationTab.at(args.tab),
        )..load(),
      ),
    ],
    child: const LeaseAttestationScreen(),
  ),
  _ => const RouteErrorScreen(),
};
