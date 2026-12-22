import '../../../core/routes/app_routes.dart';

/// Demandes de service : la liste garde l'adresse existante du menu.
abstract final class ServiceRequestRoutes() {
  static const list = RouteName.agencyTenantRequests;
  static const detail = '$list/detail';
  static const form = '$list/nouvelle';
}

const Map<String, String> serviceRequestsParents = {
  ServiceRequestRoutes.detail: ServiceRequestRoutes.list,
  ServiceRequestRoutes.form: ServiceRequestRoutes.list,
};
