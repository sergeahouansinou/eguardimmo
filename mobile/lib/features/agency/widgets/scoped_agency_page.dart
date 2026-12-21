import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../profiles/widgets/profile_route_gate.dart';
import 'agency_gate.dart';

/// Page de l'espace agence : profil actif vérifié, agence choisie, puis les
/// fournisseurs de l'écran liés à cette agence (recréés si elle change).
Widget scopedAgencyPage({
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
