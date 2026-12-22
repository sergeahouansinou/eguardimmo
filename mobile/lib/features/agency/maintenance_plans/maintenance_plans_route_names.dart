import '../../../core/routes/app_routes.dart';

/// Fiche d'un plan de maintenance, ouverte depuis la maintenance.
abstract final class MaintenancePlanRoutes() {
  static const detail = '${RouteName.agencyMaintenanceHome}/plans/detail';
}

const Map<String, String> maintenancePlansParents = {
  MaintenancePlanRoutes.detail: RouteName.agencyMaintenanceHome,
};
