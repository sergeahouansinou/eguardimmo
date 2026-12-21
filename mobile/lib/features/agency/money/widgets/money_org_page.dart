import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../profiles/widgets/profile_route_gate.dart';
import '../../widgets/agency_gate.dart';

/// Page de l'espace agence : porte du profil, organisation active, puis les
/// fournisseurs de la page. Les fournisseurs sont recréés au changement
/// d'organisation (clé = organisation), jamais partagés entre deux agences.
Widget moneyOrgPage({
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
