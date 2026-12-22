import '../../../core/routes/app_routes.dart';

/// Écrans du ménage et des entretiens : deux entrées de menu au-dessus des
/// mêmes fiches et du même formulaire.
abstract final class HousekeepingRoutes() {
  static const menage = '${RouteName.agencyHome}/menage';
  static const task = '$menage/tache';
  static const form = '$menage/nouvelle';
  static const entretiens = '${RouteName.agencyHome}/entretiens';
}
