import '../../../core/routes/app_routes.dart';

/// Fiche d'un équipement, ouverte depuis la maintenance.
abstract final class EquipmentRoutes() {
  static const detail = '${RouteName.agencyMaintenanceHome}/equipements/detail';
}

const Map<String, String> equipmentParents = {
  EquipmentRoutes.detail: RouteName.agencyMaintenanceHome,
};
