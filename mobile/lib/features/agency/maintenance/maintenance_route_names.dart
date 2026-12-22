import '../../../core/routes/app_routes.dart';

/// Fiche d'une intervention du journal de maintenance.
abstract final class MaintenanceRoutes() {
  static const journalDetail =
      '${RouteName.agencyMaintenanceHome}/journal/detail';
}

const Map<String, String> maintenanceParents = {
  MaintenanceRoutes.journalDetail: RouteName.agencyMaintenanceHome,
};
