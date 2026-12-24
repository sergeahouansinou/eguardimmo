import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/documents/pdf_renderer.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'inspections_route_names.dart';
import 'models/inspection.dart';
import 'screens/inspection_config_screen.dart';
import 'screens/inspection_detail_screen.dart';
import 'screens/inspection_element_screen.dart';
import 'screens/inspection_form_screen.dart';
import 'screens/inspection_report_screen.dart';
import 'screens/inspection_signature_screen.dart';
import 'screens/inspections_screen.dart';
import 'services/agency_inspections_service.dart';
import 'services/inspection_lookup_service.dart';
import 'services/inspection_report_builder.dart';
import 'viewmodels/inspection_config_viewmodel.dart';
import 'viewmodels/inspection_detail_viewmodel.dart';
import 'viewmodels/inspection_element_viewmodel.dart';
import 'viewmodels/inspection_form_viewmodel.dart';
import 'viewmodels/inspection_report_viewmodel.dart';
import 'viewmodels/inspection_signature_viewmodel.dart';
import 'viewmodels/inspections_viewmodel.dart';
import 'widgets/inspection_organization.dart';

Widget? agencyInspectionsPage(String? name, Object? arguments) =>
    switch (name) {
      RouteName.agencyInspections => _list(InspectionKind.entry, arguments),
      InspectionRoutes.exits => _list(InspectionKind.exit, arguments),
      RouteName.agencyInspection => resourcePage(arguments, _detail),
      InspectionRoutes.report => _report(arguments),
      InspectionRoutes.element => resourcePage(arguments, _element),
      InspectionRoutes.signature => resourcePage(arguments, _signature),
      RouteName.agencyInspectionNew => _form(arguments),
      InspectionRoutes.config => _config(),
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
        Provider<InspectionOrganization>(
          create: (_) => InspectionOrganization(organization),
        ),
        Provider<AgencyInspectionsService>(
          create: (c) => AgencyInspectionsService(c.read<ApiClient>()),
        ),
        Provider<InspectionLookupService>(
          create: (c) => InspectionLookupService(c.read<ApiClient>()),
        ),
        Provider<InspectionReportBuilder>(
          create: (c) =>
              InspectionReportBuilder(c.read<AgencyInspectionsService>()),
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

Widget _list(InspectionKind kind, Object? arguments) {
  final leaseId = switch (arguments) {
    final ResourceArgs args when args.isValid => args.id,
    _ => null,
  };
  return _page(
    (organization) => [
      ChangeNotifierProvider(
        key: ValueKey('${kind.key}|$leaseId'),
        create: (c) => InspectionsViewModel(
          c.read<AgencyInspectionsService>(),
          organization,
          kind,
          leaseId: leaseId,
        )..load(),
      ),
    ],
    InspectionsScreen(kind: kind, leaseId: leaseId),
  );
}

Widget _detail(String id) => _page(
  (organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) => InspectionDetailViewModel(
        c.read<AgencyInspectionsService>(),
        organization,
        id,
      )..load(),
    ),
  ],
  const InspectionDetailScreen(),
);

Widget _report(Object? arguments) => switch (arguments) {
  final ResourceArgs args when args.isValid => _page(
    (organization) => [
      ChangeNotifierProvider(
        key: ValueKey(args.id),
        create: (c) => InspectionReportViewModel(
          c.read<AgencyInspectionsService>(),
          c.read<InspectionLookupService>(),
          c.read<InspectionReportBuilder>(),
          c.read<PdfRenderer>(),
          organization,
          args.id,
          c.read<ProfilesViewModel>().active.label,
          initialTab: args.tab == 1 ? ReportTab.remarks : ReportTab.document,
        )..load(),
      ),
    ],
    const InspectionReportScreen(),
  ),
  _ => const RouteErrorScreen(),
};

Widget _element(String id) => _page(
  (organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) => InspectionElementViewModel(
        c.read<AgencyInspectionsService>(),
        c.read<InspectionLookupService>(),
        organization,
        id,
      )..load(),
    ),
  ],
  const InspectionElementScreen(),
);

Widget _signature(String id) => _page(
  (organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) => InspectionSignatureViewModel(
        c.read<AgencyInspectionsService>(),
        c.read<InspectionReportBuilder>(),
        c.read<AppClock>(),
        organization,
        id,
        c.read<SessionViewModel>().user?.name ?? 'Agent',
        c.read<ProfilesViewModel>().active.label,
      )..load(),
    ),
  ],
  const InspectionSignatureScreen(),
);

Widget _form(Object? arguments) {
  final args = switch (arguments) {
    final InspectionFormArgs value => value,
    final ResourceArgs value when value.isValid => InspectionFormArgs(
      leaseId: value.id,
    ),
    _ => const InspectionFormArgs(),
  };
  return _page(
    (organization) => [
      ChangeNotifierProvider(
        create: (c) => InspectionFormViewModel(
          c.read<AgencyInspectionsService>(),
          c.read<InspectionLookupService>(),
          c.read<AppClock>(),
          organization,
          initialKind: args.kind,
          initialLeaseId: args.leaseId,
        )..load(),
      ),
    ],
    const InspectionFormScreen(),
  );
}

Widget _config() => _page(
  (organization) => [
    ChangeNotifierProvider(
      create: (c) => InspectionConfigViewModel(
        c.read<InspectionLookupService>(),
        organization,
      )..load(),
    ),
  ],
  const InspectionConfigScreen(),
);
