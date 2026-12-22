import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';
import 'analytics_route.dart';
import 'models/attestation.dart';
import 'models/attestation_args.dart';
import 'models/report_kind.dart';
import 'reports_providers.dart';
import 'screens/attestations_screen.dart';
import 'screens/report_screen.dart';
import 'screens/reports_home_screen.dart';

Widget _page({
  required List<SingleChildWidget> Function(String organization) providers,
  required Widget Function(String organization) child,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: providers(organization),
      child: child(organization),
    ),
  ),
);

Widget _attestations({String? leaseId, AttestationType? type}) => _page(
  providers: (organization) =>
      attestationsProviders(organization, leaseId: leaseId, type: type),
  child: (organization) => AttestationsScreen(organization: organization),
);

Widget _report(FigureReportArgs args) => _page(
  providers: (organization) =>
      reportDetailProviders(organization, period: args.period),
  child: (organization) => ReportScreen(
    organization: organization,
    kind: args.kind,
    period: args.period,
    reportId: args.reportId,
  ),
);

/// `agencyReport` : `ResourceArgs(id)` ouvre le compte rendu `id` ;
/// `FigureReportArgs` ouvre le rapport demandé (chiffres de l'agence ou
/// compte rendu).
///
/// `agencyAttestations` : sans argument, aucun bail n'est choisi ;
/// `AttestationArgs(leaseId)` ou `ResourceArgs(leaseId)` ouvre l'écran avec
/// ce bail prérempli.
Widget? agencyReportsPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyReportsHome => _page(
    providers: reportsHomeProviders,
    child: (organization) => ReportsHomeScreen(organization: organization),
  ),
  RouteName.agencyReport => switch (arguments) {
    final FigureReportArgs args => _report(args),
    _ => resourcePage(
      arguments,
      (id) => _report(
        FigureReportArgs(kind: ReportKind.managementReport, reportId: id),
      ),
    ),
  },
  RouteName.agencyAnalytics => ProfileRouteGate(
    builder: (_) => AgencyGate(
      builder: (_, organization) => AnalyticsRoute(organization: organization),
    ),
  ),
  RouteName.agencyAttestations => switch (arguments) {
    null => _attestations(),
    final AttestationArgs args when args.isValid => _attestations(
      leaseId: args.leaseId,
      type: args.type,
    ),
    final ResourceArgs args when args.isValid => _attestations(
      leaseId: args.id,
    ),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};
