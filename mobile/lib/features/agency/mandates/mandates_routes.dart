import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';
import 'display/mandates_display_specs.dart';
import 'models/mandant.dart';
import 'models/mandate_options.dart';
import 'screens/mandant_detail_screen.dart';
import 'screens/mandants_screen.dart';
import 'screens/mandate_detail_screen.dart';
import 'screens/mandate_form_screen.dart';
import 'screens/mandates_screen.dart';
import 'screens/term_defaults_screen.dart';
import 'services/mandate_files_service.dart';
import 'services/mandate_options_service.dart';
import 'services/mandates_reporting_service.dart';
import 'services/mandates_service.dart';
import 'viewmodels/mandants_viewmodels.dart';
import 'viewmodels/mandate_files_viewmodel.dart';
import 'viewmodels/mandate_form_viewmodel.dart';
import 'viewmodels/mandate_viewmodel.dart';
import 'viewmodels/mandates_list_viewmodel.dart';
import 'viewmodels/term_defaults_viewmodel.dart';

Widget _page({
  required List<SingleChildWidget> Function(String organization) providers,
  required Widget Function(String organization) child,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider<MandatesService>(
          create: (c) => MandatesService(c.read<ApiClient>()),
        ),
        Provider<MandatesReportingService>(
          create: (c) => MandatesReportingService(c.read<ApiClient>()),
        ),
        Provider<MandateOptionsService>(
          create: (c) => MandateOptionsService(c.read<ApiClient>()),
        ),
        Provider<MandateFilesService>(
          create: (c) => MandateFilesService(c.read<ApiClient>()),
        ),
        ...providers(organization),
      ],
      child: child(organization),
    ),
  ),
);

ChangeNotifierProvider<MandatesAccessViewModel> _access(String organization) =>
    ChangeNotifierProvider(
      create: (c) =>
          MandatesAccessViewModel(c.read<MandatesService>(), organization)
            ..load(),
    );

Widget? agencyMandatesPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyMandatesHome => _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        create: (c) =>
            MandatesListViewModel(c.read<MandatesService>(), organization)
              ..load(),
      ),
      _access(organization),
      ChangeNotifierProvider(
        create: (c) => MandateFormViewModel(
          c.read<MandatesService>(),
          c.read<MandateOptionsService>(),
          organization,
        ),
      ),
      ChangeNotifierProvider<SearchOptionsViewModel<PartyOption>>(
        create: (c) =>
            partySearch(c.read<MandateOptionsService>(), organization),
      ),
      ChangeNotifierProvider<SearchOptionsViewModel<UnitOption>>(
        create: (c) =>
            unitSearch(c.read<MandateOptionsService>(), organization),
      ),
    ],
    child: (_) => const MandatesScreen(),
  ),
  RouteName.agencyMandate => resourcePage(arguments, _mandate),
  RouteName.agencyMandateNew => switch (arguments) {
    null => _form(null),
    final ResourceArgs args when args.isValid => _form(args.id),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyMandants => switch (arguments) {
    null => _page(
      providers: (organization) => [
        ChangeNotifierProvider(
          create: (c) => MandantsViewModel(
            c.read<MandatesReportingService>(),
            organization,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<MandantRow>(mandantsDisplay)..load(),
        ),
      ],
      child: (_) => const MandantsScreen(),
    ),
    final ResourceArgs args when args.isValid => _page(
      providers: (organization) => [
        ChangeNotifierProvider(
          key: ValueKey(args.id),
          create: (c) => MandantViewModel(
            c.read<MandatesReportingService>(),
            organization,
            args.id,
          )..load(),
        ),
      ],
      child: (organization) => MandantDetailScreen(organization: organization),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyMandateTerms => _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        create: (c) =>
            TermDefaultsViewModel(c.read<MandatesService>(), organization)
              ..load(),
      ),
      _access(organization),
    ],
    child: (_) => const TermDefaultsScreen(),
  ),
  _ => null,
};

Widget _mandate(String id) => _page(
  providers: (organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) =>
          MandateViewModel(c.read<MandatesService>(), organization, id)..load(),
    ),
    ChangeNotifierProvider(
      create: (c) => MandateEndRequestViewModel(
        c.read<MandatesService>(),
        organization,
        id,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          MandateDocumentsViewModel(c.read<MandatesService>(), organization, id)
            ..load(),
    ),
    ChangeNotifierProvider(
      create: (c) => MandateOverviewViewModel(
        c.read<MandatesReportingService>(),
        organization,
        id,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (c) => MandateFilesViewModel(
        c.read<MandateFilesService>(),
        MandateFilePicker.instance,
        organization,
        id,
      )..load(),
    ),
    ChangeNotifierProvider<SearchOptionsViewModel<UnitOption>>(
      create: (c) => unitSearch(c.read<MandateOptionsService>(), organization),
    ),
    _access(organization),
  ],
  child: (organization) =>
      MandateDetailScreen(organization: organization, id: id),
);

Widget _form(String? editId) => _page(
  providers: (organization) => [
    ChangeNotifierProvider(
      create: (c) => MandateFormViewModel(
        c.read<MandatesService>(),
        c.read<MandateOptionsService>(),
        organization,
        editId: editId,
      )..load(),
    ),
    ChangeNotifierProvider<SearchOptionsViewModel<PartyOption>>(
      create: (c) => partySearch(c.read<MandateOptionsService>(), organization),
    ),
    ChangeNotifierProvider<SearchOptionsViewModel<UnitOption>>(
      create: (c) => unitSearch(c.read<MandateOptionsService>(), organization),
    ),
  ],
  child: (_) => MandateFormScreen(editing: editId != null),
);
