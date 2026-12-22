import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../visits/listings/services/listings_service.dart';
import '../widgets/scoped_agency_page.dart';
import 'screens/lead_detail_screen.dart';
import 'screens/lead_form_screen.dart';
import 'screens/leads_screen.dart';
import 'services/agency_leads_service.dart';
import 'viewmodels/lead_detail_viewmodel.dart';
import 'viewmodels/lead_form_viewmodel.dart';
import 'viewmodels/leads_list_viewmodel.dart';

Widget? agencyLeadsPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyLeadsHome => scopedAgencyPage(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        create: (_) => LeadsListViewModel(
          AgencyLeadsService(context.read<ApiClient>()),
          organization,
        )..load(),
      ),
    ],
    child: const LeadsScreen(),
  ),
  RouteName.agencyLead => switch (arguments) {
    final ResourceArgs args when args.isValid => scopedAgencyPage(
      providers: (context, organization) => [
        ChangeNotifierProvider(
          key: ValueKey(args.id),
          create: (_) => LeadDetailViewModel(
            AgencyLeadsService(context.read<ApiClient>()),
            organization,
            args.id,
          )..load(),
        ),
      ],
      child: const LeadDetailScreen(),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyLeadNew => scopedAgencyPage(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        create: (_) => LeadFormViewModel(
          AgencyLeadsService(context.read<ApiClient>()),
          ListingsService(context.read<ApiClient>()),
          organization,
        )..load(),
      ),
    ],
    child: const LeadFormScreen(),
  ),
  _ => null,
};
