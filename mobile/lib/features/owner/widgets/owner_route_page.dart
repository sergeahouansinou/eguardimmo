import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/services/app_clock.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../models/owner_access.dart';
import '../services/owner_service.dart';
import 'owner_access_gate.dart';

/// Page d'un écran propriétaire : session vérifiée, accès à l'agence choisi,
/// puis un ViewModel lié à cet accès (recréé quand l'accès change).
Widget ownerRoutePage<T extends ChangeNotifier>({
  required T Function(BuildContext context, OwnerAccess access) create,
  required Widget child,
}) => ProfileRouteGate(
  builder: (_) => OwnerAccessGate(
    builder: (_, access) => ChangeNotifierProvider<T>(
      key: ValueKey(access.accessId),
      create: (c) => create(c, access),
      child: child,
    ),
  ),
);

OwnerService ownerService(BuildContext context) => context.read<OwnerService>();

AppClock ownerClock(BuildContext context) => context.read<AppClock>();
