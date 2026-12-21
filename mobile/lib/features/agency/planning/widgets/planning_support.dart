import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../viewmodels/agency_access_viewmodels.dart';

const _managerRoles = {'owner', 'admin', 'manager'};

/// Droits d'écriture du planning (propriétaire, administrateur, responsable),
/// d'après le rôle lu sur le serveur. Tant que le rôle n'est pas connu, les
/// actions restent proposées : le serveur refuse ce qui n'est pas permis.
bool canManagePlanning(BuildContext context) {
  final role = context.watch<AgencyAccessViewModel>().state.dataOrNull?.role;
  return role == null || _managerRoles.contains(role);
}

Future<Object?> openIntervention(BuildContext context, String id) =>
    Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyIntervention,
      arguments: ResourceArgs(id, tab: 2),
    );

Future<Object?> openEvent(BuildContext context, String id) =>
    Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPlanningEvent,
      arguments: ResourceArgs(id),
    );

Future<Object?> openTask(BuildContext context, String id) =>
    Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyTask,
      arguments: ResourceArgs(id),
    );
