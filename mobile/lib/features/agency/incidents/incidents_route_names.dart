import '../../../core/routes/app_routes.dart';

/// Incidents de l'agence : liste, fiche et signalement.
abstract final class IncidentRoutes() {
  static const list = '${RouteName.agencyHome}/incidents';
  static const detail = '$list/detail';
  static const form = '$list/nouveau';
}

const Map<String, String> incidentsParents = {
  IncidentRoutes.list: RouteName.agencyHome,
  IncidentRoutes.detail: IncidentRoutes.list,
  IncidentRoutes.form: IncidentRoutes.list,
};
