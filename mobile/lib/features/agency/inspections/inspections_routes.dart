import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../services/agency_service.dart';
import '../widgets/agency_gate.dart';
import 'display/inspections_display.dart';
import 'models/inspection_row.dart';
import 'screens/inspection_detail_screen.dart';
import 'screens/inspection_form_screen.dart';
import 'screens/inspections_screen.dart';
import 'services/agency_inspections_service.dart';
import 'viewmodels/inspection_composer_viewmodel.dart';
import 'viewmodels/inspection_detail_viewmodel.dart';
import 'viewmodels/inspections_viewmodel.dart';

Widget? agencyInspectionsPage(String? name, Object? arguments) =>
    switch (name) {
      RouteName.agencyInspections => _list(arguments),
      RouteName.agencyInspection => _detail(arguments),
      RouteName.agencyInspectionNew => _form(arguments),
      _ => null,
    };

Widget _page({
  required List<SingleChildWidget> Function(String organization) providers,
  required Widget Function(String organization) child,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider<AgencyInspectionsService>(
          create: (c) => AgencyInspectionsService(c.read<ApiClient>()),
        ),
        ...providers(organization),
      ],
      child: child(organization),
    ),
  ),
);

String? _leaseOf(Object? arguments) => switch (arguments) {
  final ResourceArgs args when args.isValid => args.id,
  _ => null,
};

Widget _list(Object? arguments) {
  final leaseId = _leaseOf(arguments);
  return _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        create: (c) => InspectionsViewModel(
          c.read<AgencyInspectionsService>(),
          organization,
          leaseId: leaseId,
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<InspectionRow>(inspectionsDisplay)..load(),
      ),
    ],
    child: (_) => InspectionsScreen(leaseId: leaseId),
  );
}

Widget _detail(Object? arguments) => switch (arguments) {
  final ResourceArgs args when args.isValid => _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        key: ValueKey(args.id),
        create: (c) => InspectionDetailViewModel(
          c.read<AgencyInspectionsService>(),
          organization,
          args.id,
        )..load(),
      ),
    ],
    child: (organization) => InspectionDetailScreen(
      organization: organization,
      initialTab: args.tab,
    ),
  ),
  _ => const RouteErrorScreen(),
};

Widget _form(Object? arguments) => _page(
  providers: (organization) => [
    ChangeNotifierProvider(
      create: (c) => InspectionComposerViewModel(
        c.read<AgencyInspectionsService>(),
        c.read<AgencyService>(),
        organization,
      )..load(),
    ),
  ],
  child: (_) => InspectionFormScreen(leaseId: _leaseOf(arguments)),
);
