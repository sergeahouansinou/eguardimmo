import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';
import 'compliance_providers.dart';
import 'models/compliance_args.dart';
import 'screens/certificate_detail_screen.dart';
import 'screens/certificate_form_screen.dart';
import 'screens/compliance_screen.dart';

Widget _page({
  required List<SingleChildWidget> Function(String organization) providers,
  required Widget child,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: providers(organization),
      child: child,
    ),
  ),
);

/// `agencyCertificateNew` : sans argument ou `NewCertificateArgs` = création ;
/// `ResourceArgs(id)` = renouvellement de la pièce `id`.
Widget? agencyCompliancePage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyCompliance => _page(
    providers: complianceBoardProviders,
    child: const ComplianceScreen(),
  ),
  RouteName.agencyCertificate => resourcePage(
    arguments,
    (id) => _page(
      providers: (organization) => certificateDetailProviders(organization, id),
      child: const CertificateDetailScreen(),
    ),
  ),
  RouteName.agencyCertificateNew => switch (arguments) {
    null => _form(),
    final NewCertificateArgs preset => _form(preset: preset),
    final ResourceArgs args when args.isValid => _form(renewingId: args.id),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

Widget _form({String? renewingId, NewCertificateArgs? preset}) => _page(
  providers: (organization) => certificateFormProviders(
    organization,
    renewingId: renewingId,
    preset: preset,
  ),
  child: const CertificateFormScreen(),
);
