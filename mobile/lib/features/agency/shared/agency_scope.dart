import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';

/// Page d'un domaine agence : garde de profil, organisation active, puis les
/// providers du domaine, recréés quand l'organisation change.
Widget agencyScope({
  required List<SingleChildWidget> Function(
    BuildContext context,
    String organization,
  )
  providers,
  required Widget child,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: providers(context, organization),
      child: child,
    ),
  ),
);
