import '../../../core/routes/app_routes.dart';

/// Écrans du planning d'équipe, sous celui de l'agenda.
abstract final class PlanningRoutes() {
  static const _home = RouteName.agencyPlanningHome;

  static const team = '$_home/equipe';
  static const service = '$team/service';
  static const assignment = '$team/affectation';
  static const unavailability = '$team/indisponibilite';
}
